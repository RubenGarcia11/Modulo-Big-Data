# 🚀 Big Data — Máster IA & Big Data

<p align="center">
  <img src="https://img.shields.io/badge/Python-3.12-3776AB?style=for-the-badge&logo=python&logoColor=white" alt="Python">
  <img src="https://img.shields.io/badge/Scala-2.12.21-DC322F?style=for-the-badge&logo=scala&logoColor=white" alt="Scala">
  <img src="https://img.shields.io/badge/PostgreSQL-18-4169E1?style=for-the-badge&logo=postgresql&logoColor=white" alt="PostgreSQL">
  <img src="https://img.shields.io/badge/SQL_Server-2025+-CC292B?style=for-the-badge&logo=microsoft-sql-server&logoColor=white" alt="SQL Server">
  <img src="https://img.shields.io/badge/Azure-0078D4?style=for-the-badge&logo=microsoft-azure&logoColor=white" alt="Azure">
  <img src="https://img.shields.io/badge/Jupyter-F37626?style=for-the-badge&logo=jupyter&logoColor=white" alt="Jupyter">
  <img src="https://img.shields.io/badge/Databricks-FF3621?style=for-the-badge&logo=databricks&logoColor=white" alt="Databricks">
  <img src="https://img.shields.io/badge/Pandas-150458?style=for-the-badge&logo=pandas&logoColor=white" alt="Pandas">
</p>

Repositorio central de **documentación, proyectos y prácticas** de la asignatura de **Big Data**, abarcando programación, bases de datos, despliegues Cloud y preparación de certificaciones Microsoft (**DP-800** y **DP-750**).

---

## 📌 Índice
- [💻 Prácticas](#-prácticas)
- [🐍 Python para Big Data Engineering](#-python-para-big-data-engineering)
- [🎓 Certificaciones](#-certificaciones)
- [🧪 Charlas técnicas](#-charlas-técnicas)
- [🛠️ Tecnologías](#️-tecnologías)
- [👤 Autor](#-autor)

---

## 💻 Prácticas

| # | Práctica | Temática Principal | Stack | Enlace |
|---|---|---|---|:---:|
| **1** | **Scala Básico** | Programación funcional, colecciones inmutables, OOP. | ![Scala](https://img.shields.io/badge/-Scala-DC322F?style=flat-square&logo=scala&logoColor=white) | [🔗](practicas/Practica%201%20Scala/README.md) |
| **2** | **Northwind SQL** | Consultas analíticas complejas, subconsultas y JOINs. | ![Postgres](https://img.shields.io/badge/-PostgreSQL-4169E1?style=flat-square&logo=postgresql&logoColor=white) | [🔗](practicas/Practica%202%20northwind%20sql/README.md) |
| **3** | **Análisis en Python** | Transformación de datos y limpieza (NumPy, Pandas). | ![Python](https://img.shields.io/badge/-Python-3776AB?style=flat-square&logo=python&logoColor=white) | [🔗](practicas/Practica%203%20Python/README.md) |
| **4** | **Cloud & Azure** | Arquitectura IaaS, estimación de costes y despliegues. | ![Azure](https://img.shields.io/badge/-Azure-0078D4?style=flat-square&logo=microsoft-azure&logoColor=white) | [🔗](practicas/Practica%204%20Azure/) |
| **5** | **Fundamentos Azure** | Arquitectura Medallón, OLTP vs OLAP, Data Lake. | ![Data](https://img.shields.io/badge/-Data-FF3621?style=flat-square) | [🔗](practicas/Practica%205/) |
| **6** | **Azure SQL** | Despliegue PaaS, DDL, DML, reglas de firewall. | ![Azure SQL](https://img.shields.io/badge/-Azure_SQL-0078D4?style=flat-square&logo=microsoft-azure&logoColor=white) | [🔗](practicas/Practica%206/) |
| **7** | **SonoraDB** | Interacción y exploración de metadatos en T-SQL. | ![SQL](https://img.shields.io/badge/-SQL-CC292B?style=flat-square&logo=microsoft-sql-server&logoColor=white) | [🔗](practicas/Practica%207%20SonoraDB/) |
| **8** | **SonoraDB (3 partes)** | Ejercicios T-SQL progresivos sobre SonoraDB. | ![SQL](https://img.shields.io/badge/-SQL-CC292B?style=flat-square&logo=microsoft-sql-server&logoColor=white) | [🔗](practicas/Practica%208/) |
| **10** | **CTAS y Stored Procedures** | CTAS, tablas temporales y procedimientos almacenados. | ![SQL](https://img.shields.io/badge/-SQL-CC292B?style=flat-square&logo=microsoft-sql-server&logoColor=white) | [🔗](practicas/Practica%2010/readme.md) |
| **11** | **SQL en proyectos reales** | Normalización y patrones habituales de SQL. | ![SQL](https://img.shields.io/badge/-SQL-CC292B?style=flat-square&logo=microsoft-sql-server&logoColor=white) | [🔗](practicas/Practica%2011/readme.md) |
| **12** | **Modelo estrella** | Modelado dimensional con Docker, scripts y tests. | ![Docker](https://img.shields.io/badge/-Docker-2496ED?style=flat-square&logo=docker&logoColor=white) | [🔗](practicas/Practica%2012/readme.md) |
| **13** | **Sprints de Python** | Estructuras de datos, comprehensions, funciones y recursión. | ![Python](https://img.shields.io/badge/-Python-3776AB?style=flat-square&logo=python&logoColor=white) | [🔗](practicas/Practica%2013/README.md) |
| **14** | **Smart Agriculture IoT** | Simulador de sensores IoT que genera eventos JSON Lines. | ![Python](https://img.shields.io/badge/-Python-3776AB?style=flat-square&logo=python&logoColor=white) | [🔗](practicas/Practica%2014/smart-agriculture-iot-simulator/README.md) |

---

## 🐍 Python para Big Data Engineering

Curso con teoría, ejercicios (básicos, intermedios y avanzados) y casos de estudio. Ver [README](python_big_data_engineering/README.md).

| Clase | Tema |
|---|---|
| **18** | [Clases y objetos](python_big_data_engineering/clase_18_clases_objetos/README.md) |
| **19** | [Detalles de clases y objetos](python_big_data_engineering/clase_19_detalles_clases_objetos/) |

---

## 🎓 Certificaciones

Laboratorios prácticos enfocados en los objetivos de examen de Microsoft Data.

### 🔷 DP-800: Optimización de BBDD Relacionales
| Lab | Descripción | Features |
|---|---|---|
| **[Lab 1](DP800/DP800-Lab-1/readme.md)** | Diseño de objetos, integridad, índices. | `DDL` `Integridad` |
| **[Lab 2](DP800/DP800-Lab-2/readme.md)** | Programabilidad: Vistas, UDFs, Triggers. | `T-SQL` `Stored Procs` |
| **[Lab 3](DP800/DP800-Lab-3/README.md)** | Consultas Avanzadas: JSON, CTEs, `ROW_NUMBER`. | `JSON` `Window Funcs` |
| **[Lab 4](DP800/DP800-Lab-4/readme.md)** | IA Asistida: Generación de código. | `GitHub Copilot` |
| **[Lab 5](DP800/DP800-Lab-5/README.md)** | Seguridad: Enmascaramiento y RLS. | `Data Masking` `RLS` |
| **[Lab 6](DP800/DP800-Lab-6/readme.md)** | Optimización del rendimiento de consultas. | `Query Plans` |
| **[Lab 7](DP800/DP800-Lab-7/readme.md)** | CI/CD con proyectos de base de datos SQL. | `CI/CD` `SQL Projects` |

### 🔷 DP-750: Arquitectura y Analítica
Laboratorios sobre Azure Databricks.

| Lab | Descripción |
|---|---|
| **[Lab 0](DP750/DP750-Lab-0/readme.md)** | Configuración del entorno Azure Databricks. |
| **[Lab 1](DP750/DP750-Lab-1/readme.md)** | Explorar Azure Databricks. |
| **[Lab 2](DP750/DP750-Lab-2/readme.md)** | Seleccionar y configurar el cómputo. |

---

## 🧪 Charlas técnicas

- [Terraform](EjerciciosCharlasTecnicas/terraform/README.md): ejercicios de la presentación de infraestructura como código.

---

## 🛠️ Tecnologías

- **Lenguajes:** Python 3.12, Scala 2.12, SQL (T-SQL, PL/pgSQL).
- **Bases de Datos:** PostgreSQL 18, MS SQL Server 2025+, Azure SQL.
- **Cloud & Ecosistema:** Microsoft Azure, Microsoft Fabric, Databricks.
- **Herramientas:** VS Code, IntelliJ, JupyterLab, pgAdmin, SSMS, sbt, Pandas, NumPy.

---

## 👤 Autor

**Rubén García Hernández**  
*Máster en Inteligencia Artificial y Big Data*  
[![GitHub](https://img.shields.io/badge/GitHub-RubenGarcia11-181717?style=flat-square&logo=github)](https://github.com/RubenGarcia11/Modulo-Big-Data)