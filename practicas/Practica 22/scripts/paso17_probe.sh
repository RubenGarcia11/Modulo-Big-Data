#!/bin/bash
# Sonda: que API tiene el classloader de Almond 0.14.5 para exportar las clases compiladas del notebook
clear
docker exec -i jupyter python3 - <<'PY'
import nbformat as nbf
nb = nbf.v4.new_notebook()
nb.cells = [
nbf.v4.new_code_cell('''val cl = repl.sess.frames.head.classloader
println("clase: " + cl.getClass.getName)
println("super: " + cl.getClass.getSuperclass.getName)
println("interfaces: " + cl.getClass.getInterfaces.map(_.getName).mkString(", "))'''),
nbf.v4.new_code_cell('''val cl2 = repl.sess.frames.head.classloader
println("metodos: " + cl2.getClass.getMethods.map(_.getName).filter(n => { val l = n.toLowerCase; l.contains("file") || l.contains("dict") || l.contains("class") || l.contains("bytes") }).distinct.sorted.mkString(", "))
println("tipo estatico: " + repl.sess.frames.head.getClass.getName)
println("frame metodos: " + repl.sess.frames.head.getClass.getMethods.map(_.getName).distinct.sorted.take(40).mkString(", "))'''),
]
nbf.write(nb, "/tmp/probe.ipynb")
PY
docker exec jupyter python3 /tmp/run_nb.py /tmp/probe.ipynb
