# Dashboard NébulaPlay (proyecto de Power BI, PBIP)

Proyecto con el modelo (8 tablas, 7 medidas DAX) y las 3 páginas del informe (Negocio, Contenido y soporte, Riesgo de baja).
Se abre con **Power BI Desktop** (Windows) y se guarda como `.pbix`.

## Pasos
1. Activa el formato de proyecto: Archivo → Opciones → Características en versión preliminar → **Almacenar el modelo semántico con formato TMDL** y **Almacenar informes con el formato de proyecto de Power BI (PBIP)**. Reinicia Desktop.
2. Abre `Dashboard_NebulaPlay.pbip` (Archivo → Abrir informe).
3. Inicio → **Transformar datos → Editar parámetros** → en `RutaDatos` pon la carpeta de los CSV, **con barra final**, p. ej. `C:\...\Practica 26\datos\nebulaplay\powerbi\` (usa los CSV de esa carpeta, con punto decimal, no los de `es\`). Aplicar cambios.
4. **Actualizar**. Si falla algún visual, mira el apartado de abajo.
5. Archivo → **Guardar como** → `Dashboard_NebulaPlay.pbix`. Haz una captura de cada página.

## Lo que falta pulir (no se pudo probar en Desktop al generarlo)
- Matriz de cohortes: Formato → Elementos de celda → Color de fondo (escala rojo-verde).
- Top 10 de contenidos: está filtrado por `ranking_global ≤ 10`, equivalente al Top N por horas.
- Los archivos del proyecto cumplen los esquemas oficiales de Microsoft, pero no se abrieron en Desktop.
