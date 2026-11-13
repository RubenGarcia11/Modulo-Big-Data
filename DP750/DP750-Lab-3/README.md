# Laboratorio 3: Crear y organizar objetos en Unity Catalog

Guía original: [03-create-and-organize-objects-in-unity-catalog](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/03-create-and-organize-objects-in-unity-catalog.html)

Se crea en Unity Catalog la estructura de *Lakeside University*: un catálogo, tres esquemas medallion, tablas, vistas, un volumen y una función.

> En las capturas el catálogo se llama `edu_dev_ruben`; aquí se usa `edu_dev` como en la guía.

Se importa el notebook y se adjunta a cómputo **Serverless**.

![Notebook](img/01-notebook-importado.png)

## Ejercicio 1: Catálogo y esquemas

```python
spark.sql(f"""
CREATE CATALOG IF NOT EXISTS edu_dev
MANAGED LOCATION '{storage_root.rstrip("/")}/edu_dev'
COMMENT 'Development environment for Lakeside University data platform'
""")
```

![Catálogo](img/02-catalogo.png)

```sql
CREATE SCHEMA IF NOT EXISTS edu_dev.bronze COMMENT 'Raw ingested data';
CREATE SCHEMA IF NOT EXISTS edu_dev.silver COMMENT 'Cleaned, validated and enriched data';
CREATE SCHEMA IF NOT EXISTS edu_dev.gold   COMMENT 'Aggregated, analytics-ready data';
```

![Esquemas](img/03-esquemas.png)

## Ejercicio 2: Tablas con restricciones

Las claves primarias y foráneas en Unity Catalog son informativas: no se validan al escribir.

```sql
CREATE TABLE IF NOT EXISTS edu_dev.silver.students (
  student_id BIGINT NOT NULL, first_name STRING, last_name STRING,
  email STRING, enrollment_year INT, program STRING,
  CONSTRAINT students_pk PRIMARY KEY (student_id)
);
```

![students](img/04-tabla-students.png)

```sql
CREATE TABLE IF NOT EXISTS edu_dev.silver.courses (
  course_id BIGINT NOT NULL, course_name STRING, department STRING, credits INT,
  CONSTRAINT courses_pk PRIMARY KEY (course_id)
);
```

![courses](img/05-tabla-courses.png)

```sql
CREATE TABLE IF NOT EXISTS edu_dev.silver.enrollments (
  enrollment_id BIGINT NOT NULL, student_id BIGINT, course_id BIGINT,
  semester STRING, grade DECIMAL(4,2),
  CONSTRAINT enrollments_pk PRIMARY KEY (enrollment_id),
  CONSTRAINT enrollments_student_fk FOREIGN KEY (student_id) REFERENCES edu_dev.silver.students(student_id),
  CONSTRAINT enrollments_course_fk  FOREIGN KEY (course_id)  REFERENCES edu_dev.silver.courses(course_id)
);
```

![enrollments](img/06-tabla-enrollments.png)

Después se ejecuta sin cambios la celda que inserta los datos de ejemplo.

![Datos de ejemplo](img/07-datos-ejemplo.png)

## Ejercicio 3: Vistas

Vista estándar que une las tres tablas:

```sql
CREATE OR REPLACE VIEW edu_dev.silver.vw_student_enrollments AS
SELECT CONCAT(s.first_name, ' ', s.last_name) AS full_name,
       s.email, c.course_name, c.department, e.semester, e.grade
FROM edu_dev.silver.enrollments e
JOIN edu_dev.silver.students s ON e.student_id = s.student_id
JOIN edu_dev.silver.courses  c ON e.course_id  = c.course_id;
```

![Vista](img/08-vista-estandar.png)

Vista materializada (requiere SQL warehouse):

```sql
CREATE OR REPLACE MATERIALIZED VIEW edu_dev.gold.vw_department_enrollment_stats AS
SELECT c.department,
       COUNT(*) AS total_enrollments,
       ROUND(AVG(e.grade), 2) AS avg_grade,
       COUNT(DISTINCT e.student_id) AS distinct_students
FROM edu_dev.silver.enrollments e
JOIN edu_dev.silver.courses c ON e.course_id = c.course_id
GROUP BY c.department;
```

![Vista materializada](img/09-vista-materializada.png)

Resultado: una fila por departamento (Data Science 8.18, Mathematics 7.83, Computer Science 7.32).

![Resultado](img/10-test-vista.png)

## Ejercicio 4: Volumen

```sql
CREATE VOLUME IF NOT EXISTS edu_dev.bronze.raw_files;
```

![Volumen](img/11-volumen.png)

Se escribe `students.csv` en el volumen con la celda proporcionada:

![CSV en el volumen](img/12-csv-volumen.png)

Se lee en un DataFrame:

```python
df = spark.read.csv("/Volumes/edu_dev/bronze/raw_files/students.csv", header=True, inferSchema=True)
display(df)
```

![Lectura del CSV](img/13-lectura-csv.png)

## Ejercicio 5: Función SQL

```sql
CREATE OR REPLACE FUNCTION edu_dev.silver.get_grade_classification(grade DECIMAL(4,2))
RETURNS STRING
RETURN CASE
  WHEN grade >= 8.5 THEN 'A'
  WHEN grade >= 7.0 THEN 'B'
  WHEN grade >= 5.5 THEN 'C'
  WHEN grade >= 4.0 THEN 'D'
  ELSE 'F'
END;
```

![Función](img/14-funcion.png)

```sql
SELECT enrollment_id, student_id, course_id, semester, grade,
       edu_dev.silver.get_grade_classification(grade) AS grade_classification
FROM edu_dev.silver.enrollments;
```

![Prueba de la función](img/15-test-funcion.png)

## Ejercicio 6: DDL y verificación

```sql
ALTER TABLE edu_dev.silver.students ADD COLUMNS (phone_number STRING);
```

![ALTER TABLE](img/16-alter-tabla.png)

```sql
ALTER CATALOG edu_dev SET TAGS (
  'environment' = 'development',
  'university' = 'lakeside',
  'data_classification' = 'internal'
);
```

![Tags](img/17-tags.png)

Verificación con las celdas del notebook:

![SHOW TABLES](img/18-show-tables.png)
![DESCRIBE TABLE](img/19-describe-students.png)
![DESCRIBE CATALOG](img/20-describe-catalog.png)
![Tags en information_schema](img/21-catalog-tags.png)

## Opcional: Genie Space

Se crea `Lakeside University Analytics` con las 5 tablas/vistas como fuentes.

![Fuentes](img/22-genie-fuentes.png)

Se describe la columna `enrollments.grade` con la escala de notas.

![Descripción de grade](img/23-genie-grade.png)

Al preguntar qué departamento tiene la nota media más alta, Genie responde Data Science (8.18), igual que la vista materializada.

![Chat](img/24-genie-chat.png)

## Limpieza (opcional)

```sql
DROP CATALOG IF EXISTS edu_dev CASCADE;
```
