#!/bin/bash
# Concatena los 5 notebooks en un único script Scala ejecutable en local
# (sustituye Unity Catalog/Volumes/dbutils/display por equivalentes locales).
cd "$(dirname "$0")"
NB=../notebooks/etl-techventas
OUT=pipeline_local.sc
cat prelude.scala > $OUT
for f in 01_generacion_datos/generar_datos 02_bronze/etl_bronze 03_silver/etl_silver 04_gold/etl_gold 05_delta_avanzado/delta_avanzado; do
  echo "object nb_$(basename $f) {" >> $OUT
  grep -v '^// MAGIC' $NB/$f.scala | grep -v '^// Databricks notebook source' \
   | sed -e 's#spark.sql("SELECT current_catalog()").first.getString(0)#"spark_catalog"#' \
         -e 's#^require(catalog .*#if (false) require(#' \
         -e 's#^  "Tu workspace no tiene Unity Catalog.*#  true)#' \
         -e 's#^spark.sql(s"CREATE VOLUME.*#// (sin volumes en local)#' \
         -e 's#s"/Volumes/\$catalog/\$schema/\$volumen"#Local.base#' \
         -e 's#s"/Volumes/\$catalog/default/techventas"#Local.base#' \
         -e 's#DeltaTable.forName(spark, s"\$catalog.silver.ventas")#DeltaTable.forName(spark, "silver.ventas")#' >> $OUT
  echo "}" >> $OUT
done
cat >> $OUT <<'X'
nb_generar_datos; nb_etl_bronze; nb_etl_silver; nb_etl_gold; nb_delta_avanzado
spark.stop()
X
