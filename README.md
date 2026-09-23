# 🚀 Módulo Big Data — Máster en Inteligencia Artificial y Big Data

[![Python](https://img.shields.io/badge/Python-3.12-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![Scala](https://img.shields.io/badge/Scala-2.12.21-DC322F?style=for-the-badge&logo=scala&logoColor=white)](https://www.scala-lang.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-18-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org/)
[![Microsoft Azure](https://img.shields.io/badge/Microsoft_Azure-Cloud-0078D4?style=for-the-badge&logo=microsoft-azure&logoColor=white)](https://azure.microsoft.com/)
[![SQL Server](https://img.shields.io/badge/SQL_Server-2025+-CC292B?style=for-the-badge&logo=microsoft-sql-server&logoColor=white)](https://www.microsoft.com/sql-server)
[![Jupyter](https://img.shields.io/badge/Jupyter-Lab-F37626?style=for-the-badge&logo=jupyter&logoColor=white)](https://jupyter.org/)

Bienvenido al repositorio central de **documentación, proyectos y prácticas** correspondientes a la asignatura de **Big Data**, impartida en el marco del **Máster en Inteligencia Artificial y Big Data**.

Este repositorio reúne las prácticas evaluables de la asignatura, así como los laboratorios y materiales orientados a las certificaciones oficiales de Microsoft: **DP-800** y **DP-750**.

---

## 📌 Tabla de Contenidos

- [🎯 Objetivo del Repositorio](#-objetivo-del-repositorio)
- [📂 Estructura del Proyecto](#-estructura-del-proyecto)
- [💻 Prácticas de la Asignatura](#-prácticas-de-la-asignatura)
  - [Práctica 1: Scala](#práctica-1--programación-básica-con-scala)
  - [Práctica 2: Northwind SQL](#práctica-2--northwind-sql)
  - [Práctica 3: Python](#práctica-3--python-para-análisis-de-datos)
  - [Práctica 4: Cloud & Azure](#práctica-4--cloud--microsoft-azure)
- [🎓 Certificaciones Microsoft](#-certificaciones-microsoft)
  - [Laboratorios DP-800](#laboratorios-dp-800)
  - [Laboratorios DP-750](#laboratorios-dp-750)
- [🛠️ Tecnologías y Herramientas](#️-tecnologías-y-herramientas)
- [🚀 Puesta en Marcha](#-puesta-en-marcha)
- [👤 Autor](#-autor)

---

## 🎯 Objetivo del Repositorio

El propósito de este repositorio es recopilar el código, ejercicios, informes técnicos y laboratorios desarrollados a lo largo del módulo de **Big Data**. El contenido abarca desde los fundamentos de programación funcional y tratamiento masivo de datos hasta la arquitectura en la nube y preparación de certificaciones profesionales de la industria:

1. **Fundamentos y Lenguajes para Big Data:** Dominio de Scala y Python para procesamiento y análisis de datos.
2. **Bases de Datos Relacionales y SQL Avanzado:** Modelado, consultas analíticas complejas y optimización.
3. **Infraestructura Cloud:** Planificación de costes, despliegue de recursos y gobernanza en Microsoft Azure.
4. **Certificaciones Oficiales de Datos:** Laboratorios prácticos alineados con los objetivos de examen de **Microsoft DP-800** y **Microsoft DP-750**.

---

## 📂 Estructura del Proyecto

```text
Modulo-Big-Data/
├── DP800/                                  # Laboratorios Certificación Microsoft DP-800
│   ├── DP800-Lab-1/                        # Lab 1: Diseño e implementación de objetos SQL
│   │   ├── images/                         # Capturas paso a paso
│   │   ├── laboratorio.pdf                 # Guía oficial del laboratorio
│   │   └── readme.md                       # Solución y evidencias detalladas
│   └── DP800-Lab-2/                        # Lab 2: Objetos de programabilidad con SQL
│       ├── img/                            # Evidencias del laboratorio
│       ├── readme.md                       # Solución y procedimientos
│       └── readme.pdf                      # Documento generado en PDF
│
├── DP750/                                  # Laboratorios y preparación Certificación DP-750
│
├── practicas/                              # Prácticas académicas de la asignatura
│   ├── Practica 1 Scala/                   # P1: Entornos de trabajo y programación en Scala
│   │   ├── parte1/                         # Entornos (JupyterLab, VS Code Metals, IntelliJ)
│   │   ├── parte2/                         # Programación y ejercicios funcionales
│   │   ├── parte3/                         # Mini-proyectos
│   │   └── README.md
│   │
│   ├── Practica 2 northwind sql/           # P2: Consultas analíticas SQL con PostgreSQL
│   │   ├── img/                            # Diagrama E-R y resultados de consultas
│   │   ├── respuestas.md                   # Consultas SQL resueltas y comentadas
│   │   └── README.md
│   │
│   ├── Practica 3 Python/                  # P3: Manipulación de datos con NumPy y pandas
│   │   ├── data/                           # Datasets de partida (ventas retail, etc.)
│   │   ├── notebooks/                      # Jupyter Notebooks con los ejercicios resueltos
│   │   ├── outputs/                        # Ficheros procesados generados
│   │   ├── src/                            # Scripts y funciones auxiliares
│   │   ├── requirements.txt                # Dependencias Python
│   │   └── README.md
│   │
│   └── Practica 4 Azure/                   # P4: Infraestructura y estimación de costes en Azure
│       ├── img/                            # Evidencias de despliegue en portal de Azure
│       └── resources/                      # Presupuestos detallados (Casos A, B y C en Excel)
│
└── README.md                               # Este archivo
```

---

## 💻 Prácticas de la Asignatura

### [Práctica 1 — Programación básica con Scala](practicas/Practica%201%20Scala/README.md)
- **Objetivo:** Configuración de múltiples entornos de desarrollo en Scala y resolución de problemas algorítmicos mediante programación orientada a objetos y funcional.
- **Contenido:**
  - **Parte 1 — Entornos:** Configuración de JupyterLab con Almond Kernel, Visual Studio Code con Metals + sbt, e IntelliJ IDEA Community + sbt.
  - **Parte 2 — Sintaxis y Colecciones:** Estructuras de datos inmutables, pattern matching, funciones de orden superior (`map`, `filter`, `fold`).
  - **Parte 3 — Mini proyectos:** Aplicación práctica de conceptos avanzados en Scala.

### [Práctica 2 — Northwind SQL](practicas/Practica%202%20northwind%20sql/README.md)
- **Objetivo:** Análisis relacional y extracción de información estratégica sobre el modelo de datos empresarial Northwind.
- **Entorno:** PostgreSQL 18 y pgAdmin 4.
- **Contenido:**
  - Análisis del diagrama Entidad-Relación (ER).
  - Consultas analíticas complejas documentadas en [`respuestas.md`](practicas/Practica%202%20northwind%20sql/respuestas.md): filtrado con predicados compuestos, agregaciones, agrupamientos con `HAVING`, subconsultas, `JOINs` múltiples y análisis temporal.

### [Práctica 3 — Python para Análisis de Datos](practicas/Practica%203%20Python/README.md)
- **Objetivo:** Manipulación, transformación y agregación de conjuntos de datos mediante el stack científico de Python.
- **Entorno:** Python 3.12, JupyterLab, NumPy, Pandas.
- **Contenido:**
  - 20 ejercicios prácticos abarcando tipos de datos, listas, diccionarios, matrices multidimensionales con NumPy y DataFrames con Pandas.
  - Análisis exploratorio y agregaciones sobre el dataset `ventas_retail.csv`.
  - Modularización del código en `src/` y exportación de resultados a `outputs/`.

### [Práctica 4 — Cloud & Microsoft Azure](practicas/Practica%204%20Azure/)
- **Objetivo:** Diseño de arquitectura en la nube, estimación presupuestaria y despliegue de infraestructura IaaS.
- **Contenido:**
  - Modelos de estimación de costes en Azure Pricing Calculator para tres escenarios de negocio (`PresupuestoCasoA.xlsx`, `PresupuestoCasoB.xlsx`, `PresupuestoCasoC.xlsx`).
  - Despliegue guiado de recursos en Azure: creación de Grupos de Recursos, Máquinas Virtuales (VMs), configuración de almacenamiento en disco, interfaces de red (VNet / Subnet), políticas de auto-apagado (*auto-shutdown*), presupuestos con alertas y gestión de etiquetas (*tags*).

---

## 🎓 Certificaciones Microsoft

Este repositorio incluye los laboratorios prácticos y la documentación requerida para preparar las certificaciones oficiales de Microsoft:

### Laboratorios DP-800
Laboratorios orientados al diseño, implementación y optimización de soluciones de bases de datos relacionales en SQL Server y Azure SQL:
- **[DP800 - Laboratorio 1](DP800/DP800-Lab-1/readme.md):** *Diseño e implementación de objetos de base de datos con SQL*.
  - Configuración del entorno clonando el repositorio oficial de MS Learn.
  - Creación y modelado de la base de datos `EcommerceDB`.
  - Definición de tablas, tipos de datos, restricciones de integridad (`PRIMARY KEY`, `FOREIGN KEY`, `CHECK`, `UNIQUE`), índices y esquemas.
- **[DP800 - Laboratorio 2](DP800/DP800-Lab-2/readme.md):** *Implementación de Objetos de Programabilidad con SQL*.
  - Restauración y verificación de la base de datos de ejemplo `AdventureWorksLT`.
  - Implementación de **Vistas (Views)** para desacoplar modelos relacionales complejos.
  - Creación de **Funciones Definidas por el Usuario (UDFs)** escalares y con valores de tabla.
  - Implementación de **Procedimientos Almacenados (Stored Procedures)** con parámetros de entrada/salida y control transaccional.
  - Desarrollo de **Disparadores (Triggers)** para auditoría y reglas de negocio.

### Laboratorios DP-750
Laboratorios y proyectos enfocados en la arquitectura, integración y analítica de datos en el ecosistema Microsoft:
- Modelado y transformación de datos a gran escala.
- Integración de pipelines de datos y almacenamiento analítico.
- Configuración de entornos de trabajo, seguridad y monitorización de cargas de trabajo de datos.

---

## 🛠️ Tecnologías y Herramientas

| Categoría | Tecnologías / Herramientas |
|---|---|
| **Lenguajes** | Python 3.12, Scala 2.12, SQL (T-SQL, PL/pgSQL) |
| **Bases de Datos** | PostgreSQL 18, Microsoft SQL Server 2025+, Azure SQL Database |
| **Plataformas Cloud** | Microsoft Azure (Virtual Machines, Resource Groups, Cost Management, VNets) |
| **IDEs & Editores** | Visual Studio Code, IntelliJ IDEA Community, JupyterLab, pgAdmin 4, SSMS |
| **Gestores & Build** | sbt (Scala Build Tool), pip, venv |
| **Librerías Clave** | NumPy, Pandas, Almond Kernel |

---

## 🚀 Puesta en Marcha

Para clonar y explorar este repositorio localmente:

```bash
# Clonar el repositorio
git clone https://github.com/RubenGarcia11/Modulo-Big-Data.git

# Acceder al directorio
cd Modulo-Big-Data
```

### Ejecución de Prácticas de Python
```bash
cd "practicas/Practica 3 Python"
python -m venv .venv
# En Windows:
.venv\Scripts\activate
# En Linux/macOS:
source .venv/bin/activate

pip install -r requirements.txt
jupyter lab
```

### Ejecución de Prácticas de Scala
```bash
cd "practicas/Practica 1 Scala"
# Se requiere JDK 17 y sbt instalado
# Abrir el directorio en VS Code con la extensión Metals o en IntelliJ IDEA
```

---

## 👤 Autor

- **Alumno:** Rubén García Hernández
- **Programa:** Máster en Inteligencia Artificial y Big Data
- **Repositorio:** [RubenGarcia11/Modulo-Big-Data](https://github.com/RubenGarcia11/Modulo-Big-Data)