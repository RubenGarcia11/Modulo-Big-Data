# ==============================================================
# ClearCover Insurance — Claims Data Quality Pipeline
# Lakeflow Spark Declarative Pipelines  (VERSIÓN RESUELTA)
# ==============================================================

import dlt as dp
from pyspark.sql.functions import expr, count, sum as spark_sum


# --------------------------------------------------------------
# Ejercicios 3 + 4: nulabilidad, estado y validación de tipos
# --------------------------------------------------------------

@dp.table(name='silver.claims_validated')
@dp.expect_or_drop('valid_claim_id',      'claim_id IS NOT NULL')
@dp.expect_or_drop('valid_customer_id',   'customer_id IS NOT NULL')
@dp.expect(        'valid_status',        "status IN ('OPEN', 'PENDING', 'CLOSED')")
@dp.expect_or_fail('valid_coverage',      'coverage_amount > 0')
@dp.expect_or_drop('valid_claim_date',    'claim_date IS NOT NULL')
@dp.expect_or_drop('valid_claim_amount',  'claim_amount IS NOT NULL')
@dp.expect_or_drop('non_negative_amount', 'claim_amount >= 0')
def claims_validated():
    '''Silver: reclamaciones validadas con restricciones de calidad.'''
    # try_cast devuelve NULL si no se puede convertir (col().cast() lanza
    # error en Serverless porque ANSI mode está activado por defecto).
    return (
        spark.readStream
        .table('insurance_lab_ruben.bronze.claims_raw')
        .withColumn('claim_date',   expr('try_cast(claim_date AS date)'))
        .withColumn('claim_amount', expr('try_cast(claim_amount AS decimal(12,2))'))
    )


# --------------------------------------------------------------
# Ejercicio 5: deriva de esquema — datos rescatados
# --------------------------------------------------------------

@dp.table(name='silver.claims_rescued')
def claims_rescued():
    '''Silver: reclamaciones cargadas con Auto Loader y rescue schema evolution.'''
    return (
        spark.readStream
        .format('cloudFiles')
        .option('cloudFiles.format',              'csv')
        .option('header',                         'true')
        .option('cloudFiles.schemaLocation',      '/Volumes/insurance_lab_ruben/bronze/raw_files/_schema')
        .option('cloudFiles.schemaEvolutionMode', 'rescue')
        .option('rescuedDataColumn',              '_rescued_data')
        .option('cloudFiles.inferColumnTypes',    'true')
        .load('/Volumes/insurance_lab_ruben/bronze/raw_files/')
    )


# --------------------------------------------------------------
# Gold: resumen de reclamaciones (sin cambios; se elimina el
# decorador duplicado que traía el archivo de partida)
# --------------------------------------------------------------

@dp.table(name='gold.claims_summary')
def claims_summary():
    '''Gold: nº de reclamaciones e importe total por tipo y estado.'''
    return (
        spark.read.table('insurance_lab_ruben.silver.claims_validated')
        .groupBy('claim_type', 'status')
        .agg(
            count('claim_id').alias('claim_count'),
            spark_sum('claim_amount').alias('total_claim_amount')
        )
    )
