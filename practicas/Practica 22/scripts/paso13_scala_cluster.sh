#!/bin/bash
# Paso 10 (Instalacion 2): notebook de Scala contra el cluster, ejecutado dentro del contenedor jupyter
clear
echo "== Paso 10.1: creando 02_prueba_scala.ipynb =="
docker exec -i jupyter python3 - <<'PY'
import nbformat as nbf
nb = nbf.v4.new_notebook()
nb.metadata["kernelspec"] = {"name": "scala", "display_name": "Scala 2.13.17 (Spark 4.1.4)", "language": "scala"}
nb.cells = [
nbf.v4.new_code_cell('import $ivy.`org.apache.spark::spark-sql:4.1.4`'),
nbf.v4.new_code_cell('''import java.nio.file.{Files, Path, Paths}
import java.util.Comparator

val dirClases: Path = Paths.get("/tmp/clases_notebook")

if (Files.exists(dirClases))
  Files.walk(dirClases).sorted(Comparator.reverseOrder[Path]()).forEach(p => Files.delete(p))
Files.createDirectories(dirClases)

def exportarClases(): Unit =
  for {
    frame <- repl.sess.frames
    cl = frame.classloader
    (nombre, bytes) <- cl.getClass.getMethod("newFileDict").invoke(cl).asInstanceOf[scala.collection.Map[String, Array[Byte]]]
  } {
    val destino = dirClases.resolve(nombre.replace('.', '/') + ".class")
    Files.createDirectories(destino.getParent)
    Files.write(destino, bytes)
  }

def enCluster[T](accion: => T): T = {
  exportarClases()
  accion
}'''),
nbf.v4.new_code_cell('''import org.apache.spark.sql.SparkSession

val spark = SparkSession.builder()
  .appName("prueba_cluster_scala")
  .master("spark://spark-master:7077")
  .config("spark.driver.host", "jupyter")
  .config("spark.executor.cores", "1")
  .config("spark.executor.memory", "1g")
  .config("spark.cores.max", "3")
  .config("spark.repl.class.outputDir", dirClases.toString)
  .getOrCreate()

val sc = spark.sparkContext
println(s"Version de Spark: ${spark.version}")'''),
nbf.v4.new_code_cell('''val nodos = enCluster {
  sc.parallelize(1 to 6, 6).map(_ => java.net.InetAddress.getLocalHost.getHostName).distinct().collect().sorted
}
println("Nodos que han ejecutado tareas: " + nodos.mkString(", "))
println("Suma 1..100 con lambda en el cluster: " + enCluster { sc.parallelize(1 to 100).map(x => x * 2).sum() })'''),
nbf.v4.new_code_cell('spark.stop()'),
]
nbf.write(nb, "/home/spark/notebooks/02_prueba_scala.ipynb")
print("Notebook creado")
PY
echo "== Ejecutando las celdas en el cluster (1-2 min) =="
docker exec -i jupyter sh -c 'cat > /tmp/run_nb.py' <<'PY'
import json, queue, sys
from jupyter_client.manager import start_new_kernel

path = sys.argv[1]
km, kc = start_new_kernel(kernel_name="scala", startup_timeout=180)
nb = json.load(open(path))
hubo_error = False
for i, cell in enumerate(nb["cells"], 1):
    src = cell["source"]
    code = "".join(src) if isinstance(src, list) else src
    msg_id = kc.execute(code)
    print(f"--- celda {i} ---", flush=True)
    err_text = ""
    while True:
        try:
            m = kc.get_iopub_msg(timeout=300)
        except queue.Empty:
            print("TIMEOUT esperando la celda"); hubo_error = True; break
        if m["parent_header"].get("msg_id") != msg_id:
            continue
        t, c = m["msg_type"], m["content"]
        if t == "stream":
            if c["name"] == "stdout":
                print(c["text"], end="", flush=True)
            else:
                err_text += c["text"]
        elif t in ("execute_result", "display_data"):
            print(c["data"].get("text/plain", ""))
        elif t == "error":
            hubo_error = True
            print("ERROR:", c.get("ename"), "-", str(c.get("evalue"))[:600])
        elif t == "status" and c["execution_state"] == "idle":
            break
    if hubo_error and err_text:
        print("STDERR (inicio):", err_text[:900])
    if hubo_error:
        break
kc.stop_channels()
km.shutdown_kernel(now=True)
print("RESULTADO:", "CON ERRORES" if hubo_error else "OK")
PY
docker exec jupyter python3 /tmp/run_nb.py /home/spark/notebooks/02_prueba_scala.ipynb
