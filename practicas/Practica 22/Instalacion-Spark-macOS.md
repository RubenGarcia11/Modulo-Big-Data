# Instalación de Apache Spark en macOS (Clase 25)

Guía paso a paso de lo que se ha instalado en este Mac siguiendo la
[clase 25 – Instalación de Spark](https://github.com/rodbalza/Master_IA-Modulo_Big_Data_26-27/blob/main/content/clases/contenido/clase-25-instalacion-de-spark.md)
(repositorio privado del máster), con las capturas de cada paso.
Fecha: 23/11/2026.

La clase está escrita para Windows (PowerShell y WSL). Aquí los comandos están
adaptados a macOS. Los scripts usados están en [`scripts/`](scripts/) y los ficheros
del clúster Docker en [`spark-cluster-src/`](spark-cluster-src/).

## Índice

1. [Resumen](#1-resumen)
2. [Instalación 1: Spark local (un solo nodo)](#2-instalación-1-spark-local-un-solo-nodo)
3. [Instalación 2: clúster Spark con Docker](#3-instalación-2-clúster-spark-con-docker)
4. [Problemas encontrados y diferencias con la clase](#4-problemas-encontrados-y-diferencias-con-la-clase)
5. [Uso diario: arrancar, parar y limpiar](#5-uso-diario-arrancar-parar-y-limpiar)
6. [Ficheros de esta carpeta](#6-ficheros-de-esta-carpeta)

---

## 1. Resumen

Apache Spark 4.1.4 queda instalado de dos maneras: en local, en un solo nodo
(`~/SparkLocal`), y como clúster de cinco contenedores Docker (`~/cursos/spark-cluster`).
Las dos pasaron sus pruebas de PySpark y de Scala.

| Elemento | Versión | Dónde |
| --- | --- | --- |
| Equipo | Apple Silicon (arm64), macOS 26.6.2, 16 GB de RAM, 483 GB libres | Mac |
| Java | Temurin 17.0.21.1 | `~/SparkLocal/jdk-17` |
| Spark | 4.1.4 (Scala 2.13.17) | `~/SparkLocal/spark` |
| Python y PySpark | Python 3.12.16, PySpark 4.1.4, JupyterLab 4.6.6 | `~/SparkLocal/workspace/.venv` |
| Kernel de Scala local | Almond 0.15.0, Scala 2.13.18 | mismo `.venv` |
| Clúster Docker | Imagen `spark-curso:4.1.4` (Python 3.10.12, Almond 0.14.5, Scala 2.13.17): 1 master, 3 workers de 2 núcleos y 2 GB, 1 JupyterLab | `~/cursos/spark-cluster` |

Se han probado todas las secciones de la clase hasta la 12 (incluidas Scala 10.5–10.8, `spark-shell`, persistencia y
tablas Hive). No se ha probado el ajuste de recursos para equipos de 8 GB, porque este Mac tiene 16 GB.

---

## 2. Instalación 1: Spark local (un solo nodo)

Todo queda aislado en `~/SparkLocal`, sin tocar el sistema ni el PATH global. De la clase no
hacen falta `winutils`, `hadoop.dll`, Visual C++ ni los permisos de PowerShell, porque son solo
de Windows.

### Paso 0 · Comprobar el equipo

Se revisa la arquitectura, la RAM, el disco y qué hay ya instalado. El Mac es arm64, tiene 16 GB
de RAM, Homebrew, Docker 29.8.1 y Python 3.12 de Homebrew, pero su Java por defecto es el 25, no
el 17 que pide la clase.

```bash
uname -m; sw_vers -productVersion
echo $(( $(sysctl -n hw.memsize) / 1073741824 ))   # RAM en GB
df -h ~ | tail -1
which brew; java -version 2>&1 | head -1; python3 --version
ls /opt/homebrew/bin/python3.12; docker --version
```

![Paso 0: comprobación del equipo](capturas/00-comprobacion.png)

### Pasos 1 y 2 · Carpetas y Java 17

Se crea la estructura de carpetas y se descarga Temurin 17 para Apple Silicon (`aarch64`), sin
instalador. El `tar` con `--strip-components=3` deja `bin/java` directamente dentro de `jdk-17`.

```bash
mkdir -p ~/SparkLocal/{jdk-17,spark,tmp,tools/cache/coursier,tools/cache/ivy2,workspace/.vscode,workspace/notebooks}
cd ~/SparkLocal
curl -L -o tools/jdk17.tar.gz "https://api.adoptium.net/v3/binary/latest/17/ga/mac/aarch64/jdk/hotspot/normal/eclipse"
tar -xzf tools/jdk17.tar.gz -C jdk-17 --strip-components=3
rm tools/jdk17.tar.gz
./jdk-17/bin/java -version
```

Resultado esperado: `openjdk version "17.0.21.1"` de Temurin.

![Pasos 1 y 2: Java 17 instalado](capturas/01-java17.jpg)

### Pasos 3 y 4 · Apache Spark 4.1.4 y script de activación

Se descarga `spark-4.1.4-bin-hadoop3.tgz` y se descomprime en `~/SparkLocal/spark`. Después se
crea `activar_entorno.sh`, que fija las variables solo en la terminal donde se ejecute con `source`.

```bash
cd ~/SparkLocal
curl -fL -o tools/spark.tgz https://dlcdn.apache.org/spark/spark-4.1.4/spark-4.1.4-bin-hadoop3.tgz
tar -xzf tools/spark.tgz -C spark --strip-components=1 && rm tools/spark.tgz
```

```bash
# ~/SparkLocal/workspace/activar_entorno.sh  (uso: source activar_entorno.sh)
export SPARK_LOCAL_ROOT="$HOME/SparkLocal"
export JAVA_HOME="$SPARK_LOCAL_ROOT/jdk-17"
export SPARK_HOME="$SPARK_LOCAL_ROOT/spark"
export SPARK_LOCAL_DIRS="$SPARK_LOCAL_ROOT/tmp"
export COURSIER_CACHE="$SPARK_LOCAL_ROOT/tools/cache/coursier"
export PATH="$JAVA_HOME/bin:$SPARK_HOME/bin:$SPARK_LOCAL_ROOT/tools:$PATH"
if [ -f "$SPARK_LOCAL_ROOT/workspace/.venv/bin/activate" ]; then
  source "$SPARK_LOCAL_ROOT/workspace/.venv/bin/activate"
  export PYSPARK_PYTHON="$SPARK_LOCAL_ROOT/workspace/.venv/bin/python"
  export PYSPARK_DRIVER_PYTHON="$PYSPARK_PYTHON"
fi
echo "Entorno Spark 4.1.4 (Java 17 + Python 3.12) activado."
java -version
```

Verificación: `spark-submit --version` debe mostrar `version 4.1.4` y `Using Scala version 2.13.17`.
Los avisos sobre el nombre de host y el «loopback» son normales.

![Pasos 3 y 4: Spark 4.1.4 y entorno activado](capturas/02-spark-activacion.jpg)

### Paso 5 · Python 3.12, PySpark 4.1.4 y JupyterLab

Se crea el entorno virtual con el Python 3.12 de Homebrew, se instalan `pyspark==4.1.4`,
`jupyterlab` e `ipykernel`, se registra el kernel y se le inyectan las variables de entorno con un
pequeño script de Python (en la clase se hace con PowerShell).

```bash
cd ~/SparkLocal/workspace
/opt/homebrew/bin/python3.12 -m venv .venv
source activar_entorno.sh
python -m pip install --upgrade pip
pip install pyspark==4.1.4 jupyterlab ipykernel
python -m ipykernel install --sys-prefix --name pyspark-414 --display-name "PySpark 4.1.4 (Python 3.12)"
```

```python
import json, os
root = os.path.expanduser("~/SparkLocal")
p = f"{root}/workspace/.venv/share/jupyter/kernels/pyspark-414/kernel.json"
k = json.load(open(p))
k["env"] = {
  "JAVA_HOME": f"{root}/jdk-17", "SPARK_HOME": f"{root}/spark", "SPARK_LOCAL_DIRS": f"{root}/tmp",
  "PYSPARK_PYTHON": f"{root}/workspace/.venv/bin/python",
  "PYSPARK_DRIVER_PYTHON": f"{root}/workspace/.venv/bin/python",
}
json.dump(k, open(p, "w"), indent=2)
```

![Paso 5: entorno virtual y kernel registrado](capturas/03-venv-pyspark-instalacion.jpg)

En esta captura `jupyter kernelspec list` no mostraba `pyspark-414`: era la caché de comandos de
zsh (ver [problemas](#4-problemas-encontrados-y-diferencias-con-la-clase)). Tras `rehash`:

```bash
rehash
which jupyter python
python -m jupyter kernelspec list
pip list | grep -i -E "^(pyspark|jupyterlab|ipykernel) "
```

![Paso 5: el kernel pyspark-414 ya aparece](capturas/04-kernel-pyspark.jpg)

### Paso 6 · Kernel de Scala (Almond 0.15.0, Scala 2.13.18)

Se usa Coursier para Apple Silicon (en la clase es el `cs.exe` de Windows) y después se fija `java`
y las opciones `--add-opens` de Java 17 en el `kernel.json`.

```bash
cd ~/SparkLocal/tools
curl -fL -o cs.gz https://github.com/coursier/launchers/raw/master/cs-aarch64-apple-darwin.gz
gunzip -f cs.gz && chmod +x cs && xattr -d com.apple.quarantine cs 2>/dev/null
rehash
cd ~/SparkLocal/workspace
cs launch almond:0.15.0 --scala 2.13.18 -- --install --force --id scala-213-spark \
  --display-name "Scala 2.13.18 (Spark Aislado)" \
  --jupyter-path "$HOME/SparkLocal/workspace/.venv/share/jupyter/kernels"
```

```python
import json, os
root = os.path.expanduser("~/SparkLocal")
p = f"{root}/workspace/.venv/share/jupyter/kernels/scala-213-spark/kernel.json"
k = json.load(open(p))
if k["argv"][0] == "java":
    k["argv"][0] = f"{root}/jdk-17/bin/java"
mods = ["java.lang","java.lang.invoke","java.lang.reflect","java.io","java.net","java.nio","java.util",
        "java.util.concurrent","java.util.concurrent.atomic","sun.nio.ch","sun.nio.cs",
        "sun.security.action","sun.util.calendar"]
k["env"] = {"JAVA_HOME": f"{root}/jdk-17", "SPARK_LOCAL_DIRS": f"{root}/tmp",
  "COURSIER_CACHE": f"{root}/tools/cache/coursier",
  "JDK_JAVA_OPTIONS": " ".join(f"--add-opens=java.base/{m}=ALL-UNNAMED" for m in mods)}
json.dump(k, open(p, "w"), indent=2)
```

Resultado: `jupyter kernelspec list` muestra `pyspark-414` y `scala-213-spark`. El kernel
`scala-2-12-21` de `~/Library/Jupyter` ya existía antes y no se ha tocado.

![Paso 6: kernel de Scala instalado](capturas/05-kernel-scala.jpg)

### Paso 7 · Configuración de VS Code

Se crea `~/SparkLocal/workspace/.vscode/settings.json` con el intérprete del `.venv` y las
variables de entorno de la terminal integrada (clave `terminal.integrated.env.osx` en vez de
`.windows`). Lo genera [`scripts/paso7.sh`](scripts/paso7.sh). Después se abre la carpeta
`~/SparkLocal/workspace` en VS Code con las extensiones Python y Jupyter.

```bash
bash scripts/paso7.sh
```

### Paso 8 · Pruebas de verificación

Son los dos notebooks de la clase (`prueba_pyspark.ipynb` y `prueba_scala.ipynb`) con las rutas de
Windows cambiadas por `~/SparkLocal`. Se ejecutan desde la terminal con `jupyter nbconvert --execute`
mediante [`scripts/paso8.sh`](scripts/paso8.sh), que además crea los notebooks. Comprueban RDD con
lambdas, UDF, Dataset tipado y escritura y lectura de Parquet.

```bash
bash scripts/paso8.sh pyspark
bash scripts/paso8.sh scala      # la primera vez tarda 1-3 minutos (descarga de JARs)
```

PySpark: Python 3.12.16, Spark 4.1.4, `RDD map + lambda: [6, 8, 10]` y la tabla de notas con
`Sobresaliente`/`Aprobado`. El aviso `NativeCodeLoader` es normal en Mac.

![Paso 8: prueba de PySpark](capturas/06-prueba-pyspark.jpg)

Scala: Spark 4.1.4, el mismo RDD, el DataFrame, el Dataset filtrado y la lectura del Parquet.

![Paso 8: prueba de Scala](capturas/07-prueba-scala.jpg)

---

## 3. Instalación 2: clúster Spark con Docker

Cinco contenedores creados desde una misma imagen, `spark-curso:4.1.4`: `spark-master`, tres
workers (2 núcleos y 2 GB cada uno) y `jupyter`. El clúster ofrece 6 núcleos y 6 GB. Docker Desktop
29.8.1 ya estaba instalado y tiene asignados 8 CPUs y unos 9,7 GB de RAM, suficiente para los tres
workers y JupyterLab. En Mac no hace falta WSL ni el fichero `.wslconfig` de la clase.

### Paso 1 · Crear el proyecto

Los ficheros del proyecto (`Dockerfile`, `docker-compose.yml` y `conf/spark-defaults.conf`) están
en [`spark-cluster-src/`](spark-cluster-src/). El script [`scripts/paso9_proyecto.sh`](scripts/paso9_proyecto.sh)
los copia a `~/cursos/spark-cluster`, que no está en una carpeta sincronizada (la clase avisa contra
OneDrive; aquí sería iCloud), y comprueba que Docker responde y que el compose es válido.

```bash
bash scripts/paso9_proyecto.sh
```

![Paso 1: proyecto creado y Docker listo](capturas/08-proyecto-docker.jpg)

El `Dockerfile` y el `docker-compose.yml` son los de la clase con tres cambios necesarios en Mac,
explicados en la sección 4: un `log4j2.properties` creado a mano, un `chmod` del kernel de Scala y
`-Duser.home=/home/spark` en las opciones de Java de Jupyter.

### Paso 2 · Construir la imagen

Parte de la imagen oficial `spark:4.1.4-scala2.13-java17-python3-ubuntu` (multiarquitectura,
funciona en arm64) e instala JupyterLab, pandas, pyarrow y el kernel de Scala Almond 0.14.5. La
primera construcción descarga la imagen base; después se aprovecha la caché.

```bash
cd ~/cursos/spark-cluster
docker compose build
docker images spark-curso
docker run --rm spark-curso:4.1.4 /opt/spark/bin/spark-submit --version
docker run --rm spark-curso:4.1.4 python3 -c "import pyspark, sys; print('PySpark', pyspark.__version__, '| Python', sys.version.split()[0])"
docker run --rm spark-curso:4.1.4 jupyter kernelspec list
```

Resultado: imagen de 3,71 GB, Spark 4.1.4 con Scala 2.13.17 y OpenJDK 17.0.21, PySpark 4.1.4 con
Python 3.10.12, y los kernels `python3` y `scala`.

![Paso 2: imagen construida y comprobada](capturas/11-imagen-construida.jpg)

### Paso 3 · Arrancar el clúster

```bash
docker compose up -d
docker compose ps
curl -s http://localhost:8080/json/ | python3 -c "import sys,json; d=json.load(sys.stdin); print('Alive Workers:', len([w for w in d['workers'] if w['state']=='ALIVE']), '| Cores:', d['cores'], '| Memory MB:', d['memory'])"
```

Resultado: los cinco contenedores en `Up` y `Alive Workers: 3 | Cores: 6 | Memory MB: 6144`. El
filtro `Registering worker` de la clase sale vacío porque la imagen tiene los logs en nivel WARN y
ese mensaje es INFO.

![Paso 3: clúster arrancado](capturas/12-cluster-arrancado.jpg)

El mismo clúster visto en Docker Desktop: el proyecto `spark-cluster` con sus cinco contenedores en marcha (master, tres workers y `jupyter`) y los puertos publicados.

![Docker Desktop con el proyecto spark-cluster](capturas/30-docker-desktop.jpg)

### Paso 4 · Interfaces web

| Dirección | Qué muestra |
| --- | --- |
| `http://localhost:8080` | Master: 3 workers vivos, 6 núcleos y 6,0 GiB |
| `http://localhost:8081`, `:8082`, `:8083` | Cada worker |
| `http://localhost:8888/lab?token=spark` | JupyterLab (token `spark`) |
| `http://localhost:4040` | Aplicación de Spark activa del notebook |

Los enlaces a workers de la página del master usan nombres internos de Docker; hay que abrirlos con
`localhost` y su puerto.

![Paso 4: interfaz del master en el puerto 8080](capturas/14-master-ui-8080.jpg)

![Paso 4: JupyterLab con el notebook 01_prueba_pyspark](capturas/15-jupyterlab-8888.jpg)

### Paso 5 · Prueba de PySpark en el clúster

El notebook `01_prueba_pyspark.ipynb` (celdas 9.2 a 9.6 de la clase) se crea y se ejecuta dentro del
contenedor `jupyter` con [`scripts/paso12_pyspark_cluster.sh`](scripts/paso12_pyspark_cluster.sh).
Queda guardado en `~/cursos/spark-cluster/notebooks`, listo para abrirlo en JupyterLab.

```bash
bash scripts/paso12_pyspark_cluster.sh
```

Resultado: `Master: spark://spark-master:7077`, `Filas: 1000000`, las tareas se reparten por
`spark-worker-1`, `spark-worker-2` y `spark-worker-3`, y el resumen de ventas se guarda como Parquet
en `datos/resumen_ventas` (una carpeta del Mac, con `_SUCCESS`).

![Paso 5: PySpark repartido por los tres workers](capturas/13-pyspark-cluster.jpg)

### Paso 6 · Prueba de Scala en el clúster

El notebook `02_prueba_scala.ipynb` (secciones 10.2 a 10.4 de la clase, más una prueba de lambdas
distribuidas) se genera con [`scripts/paso13_scala_cluster.sh`](scripts/paso13_scala_cluster.sh).
Ejecuta las celdas con el cliente de Jupyter en lugar de `nbconvert`, por el motivo explicado en la
sección 4.

```bash
bash scripts/paso13_scala_cluster.sh
```

Resultado: `Version de Spark: 4.1.4`, los nodos `spark-worker-1, spark-worker-2, spark-worker-3` y
`Suma 1..100 con lambda en el cluster: 10100.0`.

![Paso 6: Scala en el clúster, resultado correcto](capturas/25-scala-cluster-ok.jpg)

### Paso 7 · Scala: DataFrames, lectura cruzada, lambdas, UDF y RDD (secciones 10.5 a 10.8 de la clase)

Con la sesión de Scala ya conectada (paso 6), se ejecutan los DataFrames, la lectura del Parquet que
escribió PySpark y las celdas con lambdas, UDF y RDD dentro de `enCluster { ... }`. El notebook
`02b_scala_dataframes_udf.ipynb` se crea y ejecuta con [`scripts/paso18_scala_10_5_a_10_8.sh`](scripts/paso18_scala_10_5_a_10_8.sh).

```bash
bash scripts/paso18_scala_10_5_a_10_8.sh
```

Resultado: la tabla por ciudad (Bilbao 110.0, Madrid 200.5, Sevilla 150.0), el Parquet de PySpark leído desde
Scala (los dos lenguajes comparten `/opt/datos`), `RDD map: 15150.0`, la UDF con IVA (12.1 y 24.2) y
`Dataset map: 0,2,4,6,8`.

![Paso 7: Scala con DataFrames, UDF y RDD](capturas/26-scala-10-5-a-10-8.jpg)

### Paso 8 · `spark-shell` dentro del contenedor

`spark-shell` es la consola oficial de Scala de Spark. Lee `spark-defaults.conf`, se conecta solo al clúster y
envía sus clases a los executors sin necesidad de `enCluster`. Se ha probado con [`scripts/paso19_spark_shell.sh`](scripts/paso19_spark_shell.sh),
que equivale a abrir una terminal en JupyterLab y ejecutar:

```bash
docker exec -i jupyter /opt/spark/bin/spark-shell
scala> sc.parallelize(1 to 100, 6).map(_ * 2).sum()
```

Resultado: `master = spark://spark-master:7077` y `val res0: Double = 10100.0`.

![Paso 8: spark-shell en el clúster](capturas/27-spark-shell.jpg)

### Paso 9 · Comprobar la persistencia (sección 11 de la clase)

`docker compose down` borra los cinco contenedores, pero los notebooks y la carpeta `datos` (carpetas del Mac)
y el volumen `metastore` se conservan. [`scripts/paso20_persistencia.sh`](scripts/paso20_persistencia.sh) borra el clúster,
lista `datos/resumen_ventas`, lo recrea con `docker compose up -d`, espera a los 3 workers y lee el Parquet con
contenedores nuevos.

```bash
bash scripts/paso20_persistencia.sh
```

Resultado: la tabla de ventas (Madrid, Sevilla, Valencia) se lee igual y los cinco contenedores vuelven a `Up`.

![Paso 9: datos intactos tras down y up](capturas/28-persistencia.jpg)

| Comando | Contenedores | Notebooks y `datos` | Catálogo (`metastore`) |
| --- | --- | --- | --- |
| `docker compose stop` | Se detienen | Se conservan | Se conserva |
| `docker compose down` | Se borran | Se conservan | Se conserva |
| `docker compose down -v` | Se borran | Se conservan | **Se borra** |

### Paso 10 · Tablas persistentes con Hive metastore (sección 12 de la clase)

Con `enableHiveSupport()` Spark guarda el catálogo en Apache Derby (volumen `metastore`) y los datos de las tablas
en `/opt/datos/warehouse`. [`scripts/paso21_hive.sh`](scripts/paso21_hive.sh) crea el notebook `03_tablas_persistentes.ipynb`, guarda
la tabla `tienda.resumen_ventas` con `saveAsTable`, ejecuta `docker compose down` y `up -d`, y la lee **por su nombre**
con `spark.table(...)` en un clúster nuevo.

```bash
bash scripts/paso21_hive.sh
```

Resultado: la tabla se encuentra tras recrear los contenedores y sus ficheros están en el Mac, en
`datos/warehouse/tienda.db/resumen_ventas` (`_SUCCESS` y un `part-....snappy.parquet`). Los avisos `ObjectStore ... Version
information not found in metastore` son normales la primera vez que Derby crea el catálogo.

![Paso 10: tabla leída por nombre tras recrear el clúster](capturas/29-tabla-hive-persistente.jpg)

Reglas del catálogo (de la clase): solo una sesión con `enableHiveSupport()` a la vez (Derby es embebido), reiniciar
el kernel si ya había una sesión sin Hive, y no usar `docker compose down -v` si se quieren conservar las tablas.

---

## 4. Problemas encontrados y diferencias con la clase

Orden cronológico. Cada problema aparece con su causa y la solución aplicada.

### 4.1 Pegar bloques largos en Terminal

Un bloque con un `heredoc` largo se cortó a mitad y la terminal quedó esperando (`heredoc>`).
Solución: los pasos largos están en scripts dentro de `scripts/`, que se ejecutan con `bash`.
(Si pasa, se cancela con Ctrl+C.)

### 4.2 `jupyter kernelspec list` no mostraba `pyspark-414`

Causa: zsh guarda en caché la ubicación de los comandos y seguía usando el `jupyter` global.
Solución: `rehash` (visible en la captura del paso 5 de la instalación 1).

### 4.3 La imagen Docker no se construye: falta `/opt/spark/conf`

El bloque 6 del Dockerfile copia `log4j2.properties.template`, que no existe: la imagen oficial de
Spark 4.1.4 no trae la carpeta `/opt/spark/conf`.

![Error de la construcción](capturas/09-error-build-log4j.jpg)

![Diagnóstico: /opt/spark/conf no existe](capturas/10-diagnostico-conf.jpg)

Solución en el `Dockerfile`: crear la carpeta y escribir el `log4j2.properties` con nivel WARN.

```dockerfile
RUN mkdir -p /opt/spark/conf \
 && printf '%s\n' \
    'rootLogger.level = warn' \
    'rootLogger.appenderRef.stdout.ref = console' \
    'appender.console.type = Console' \
    'appender.console.name = console' \
    'appender.console.target = SYSTEM_ERR' \
    'appender.console.layout.type = PatternLayout' \
    'appender.console.layout.pattern = %d{yy/MM/dd HH:mm:ss} %p %c{1}: %m%n%ex' \
    > /opt/spark/conf/log4j2.properties
```

### 4.4 El kernel de Scala del clúster muere al arrancar

Al ejecutar el notebook de Scala en el contenedor: `Kernel died before replying to kernel_info`.

![El kernel muere a los segundos](capturas/16-error-kernel-scala-cluster.jpg)

Lanzando el kernel a mano apareció `ClassNotFoundException: coursier.bootstrap.launcher.Launcher`:

![ClassNotFoundException del lanzador](capturas/17-diagnostico-kernel-scala.jpg)

Causa: `launcher.jar` tiene permisos `-rwx------` y es de `root`, y Jupyter se ejecuta como el usuario
`spark`, que no puede leerlo.

![Permisos de launcher.jar](capturas/18-diagnostico-permisos-jar.jpg)

Solución: un bloque nuevo en el `Dockerfile`, tras instalar el kernel (así se reutiliza la caché de
los bloques anteriores):

```dockerfile
RUN chmod -R a+rX /usr/local/share/jupyter/kernels/scala \
 && ls -la /usr/local/share/jupyter/kernels/scala
```

### 4.5 `NoSuchFileException: /nonexistent/.cache/almond/...`

Con los permisos arreglados el kernel arrancaba y fallaba al crear su caché: el usuario `spark` de la
imagen oficial tiene como carpeta personal `/nonexistent`, y Java usa esa, no la variable `HOME` del
Dockerfile.

![Error por la carpeta personal](capturas/19-diagnostico-home.jpg)

Solución: añadir `-Duser.home=/home/spark` a `JDK_JAVA_OPTIONS` del servicio `jupyter` en
`docker-compose.yml` y recrear el contenedor (`docker compose up -d`).

### 4.6 `nbconvert` falla con `KeyError: 'traceback'`

Almond devuelve los errores sin el campo `traceback`, y `nbconvert` no lo tolera, así que ocultaba el
error real de la celda.

![KeyError en nbconvert](capturas/20-error-nbconvert-traceback.jpg)

Solución: el script `scripts/paso13_scala_cluster.sh` ejecuta las celdas con `jupyter_client` y
muestra los errores de Scala tal cual. En JupyterLab, donde se usa el notebook de forma interactiva,
esto no ocurre.

### 4.7 Celda 10.3 de la clase: `newFileDict is not a member of ammonite.util.ReplClassLoader`

La celda que exporta las clases compiladas del notebook usa `frame.classloader.newFileDict`. Con
Almond 0.14.5 el tipo estático es `ReplClassLoader`, que no declara ese método.

![Error de compilación en la celda 10.3](capturas/21-error-newFileDict.jpg)

Una sonda por reflexión mostró que en ejecución el objeto sí es `ammonite.runtime.SpecialClassLoader`,
que tiene `newFileDict`:

![Sonda del classloader](capturas/22-sonda-classloader.jpg)

Pero hacer un cast a esa clase tampoco compila, porque su JAR no está en el classpath de las celdas:

![El cast no compila](capturas/24-error-specialclassloader.jpg)

Solución: llamar al método por reflexión, que no necesita el tipo en compilación. La celda 10.3
queda así (solo cambia el bucle `for` de `exportarClases`):

```scala
def exportarClases(): Unit =
  for {
    frame <- repl.sess.frames
    cl = frame.classloader
    (nombre, bytes) <- cl.getClass.getMethod("newFileDict").invoke(cl)
                         .asInstanceOf[scala.collection.Map[String, Array[Byte]]]
  } {
    val destino = dirClases.resolve(nombre.replace('.', '/') + ".class")
    Files.createDirectories(destino.getParent)
    Files.write(destino, bytes)
  }
```

### 4.8 Otras diferencias con la clase

- La propia clase usa versiones distintas de Scala en cada instalación: 2.13.18 con Almond 0.15.0 en
  local y 2.13.17 con Almond 0.14.5 en Docker (porque Spark 4.1.4 está compilado con 2.13.17). Se ha
  respetado cada una.
- El Python de la imagen Docker es el 3.10.12 de la imagen oficial; el local usa 3.12.16.
- En el clúster los logs están en nivel WARN, por eso no salen los mensajes INFO de registro de workers.

---

## 5. Uso diario: arrancar, parar y limpiar

**Spark local** (JupyterLab en `http://localhost:8888`):

```bash
cd ~/SparkLocal/workspace
source activar_entorno.sh
jupyter lab            # Ctrl+C dos veces para parar
```

**Clúster Docker:**

```bash
cd ~/cursos/spark-cluster
docker compose up -d       # arrancar
docker compose ps          # estado
docker compose down        # parar y quitar contenedores (notebooks y datos se conservan)
```

- No ejecutes a la vez `jupyter lab` local y el clúster: ambos usan los puertos 8888 y 4040.
- Con el clúster y un notebook activo se reservan 3 núcleos; ejecuta `spark.stop()` o cierra el kernel al terminar.
- El clúster se ha dejado **arrancado** al acabar la instalación; páralo si no lo usas para liberar RAM.
- `docker compose down -v` borra además el volumen `metastore` (catálogo de tablas).

**Desinstalar lo local:** cierra terminales y VS Code, copia `~/SparkLocal/workspace/notebooks` si
quieres conservarlos y borra la carpeta `~/SparkLocal`.

---

## 6. Ficheros de esta carpeta

| Fichero | Contenido |
| --- | --- |
| `Instalacion-Spark-macOS.md` | Esta guía |
| `capturas/` | Capturas de pantalla de cada paso y de los errores |
| `scripts/paso7.sh` | settings.json de VS Code |
| `scripts/paso8.sh`, `scripts/crear_notebook.py` | Notebooks de prueba locales (PySpark y Scala) |
| `scripts/paso9_proyecto.sh` | Copia el proyecto del clúster a `~/cursos/spark-cluster` |
| `scripts/paso10_build.sh` | Construye y comprueba la imagen |
| `scripts/paso11_up.sh` | Arranca el clúster y lo comprueba |
| `scripts/paso12_pyspark_cluster.sh` | Prueba de PySpark en el clúster |
| `scripts/paso13_scala_cluster.sh` | Prueba de Scala en el clúster |
| `scripts/paso18_scala_10_5_a_10_8.sh`, `paso19_spark_shell.sh`, `paso20_persistencia.sh`, `paso21_hive.sh`, `run_nb.py` | Pruebas de las secciones 10.5–12 de la clase |
| `scripts/paso14_fix_scala.sh`, `paso15_fix_home.sh`, `paso16_scala.sh`, `paso17_probe.sh`, `diagnostico_scala*.sh` | Scripts de diagnóstico y reparación usados en la sección 4 |
| `spark-cluster-src/` | `Dockerfile`, `docker-compose.yml` y `conf/spark-defaults.conf` finales |
