# Práctica 26 · Dengeki Senmetsusen (Lakehouse Medallion + ML con PySpark)

## Estado

| Parte | Estado | Notas |
| --- | --- | --- |
| Notebooks 01–06 + comprobación (07) | ✅ ejecutados con salidas | `notebooks/nebulaplay/` |
| Catálogo Bronze/Silver/Gold/ML | ✅ 6 + 7 + 7 + 4 tablas | igual que el enunciado |
| 8 gráficos | ✅ | `datos/nebulaplay/figuras/` |
| `metricas.json` y modelo GBT | ✅ | `datos/nebulaplay/modelos/` |
| CSV para Power BI (8) | ✅ | `datos/nebulaplay/powerbi/` |
| Dashboard Power BI | ⚠️ proyecto PBIP listo, falta abrirlo en Desktop | Se entrega en la carpeta `powerbi/` como proyecto PBIP (modelo + 3 páginas), validado contra los esquemas oficiales pero **no abierto en Desktop**. El `.pbix` solo se genera desde Power BI Desktop (Windows): abrir el `.pbip` y Guardar como `.pbix` (ver `powerbi/INSTRUCCIONES.md`, que incluye también el montaje manual). En Power BI web hay además un modelo `NebulaPlay` con las medidas y un informe con 4 tarjetas, hecho como prueba. Los CSV con coma decimal para la web están en `datos/nebulaplay/powerbi/es/` |

## Diferencias con el enunciado

- **Docker no estaba en marcha**, así que no usé el clúster de 5 contenedores. Ejecuté PySpark 4.1.4 en modo `local[*]` con Hive metastore (Derby) local. Los notebooks son los mismos; solo cambia `BASE` (ruta local en vez de `/opt/datos/nebulaplay`).
- Spark necesita Java 17/21. Con Java 25 falla (`getSubject is not supported`), así que usé un JDK 21.
- Para entregar quité el warehouse, el metastore, la carpeta `raw` (145 MB) y la configuración local de Spark. Se regeneran ejecutando los notebooks 01 a 06 en orden.
- Las salidas coinciden con las esperadas: filas de Bronze/Silver, informe de calidad, fotos mensuales (6,54 / 5,84 / 4,89 / 4,87 / 4,88 %) y AUC-ROC 0,821 (LR) y 0,845 (GBT). El GBT elegido fue `maxDepth=3, maxIter=80`, y no 40 como en el enunciado, por la aleatoriedad de la validación.

## Métricas (test fuera de tiempo, julio de 2026)

| modelo | auc_roc | auc_pr | precision | recall | lift top10 |
| --- | --- | --- | --- | --- | --- |
| Regresión logística | 0,821 | 0,215 | 0,122 | 0,780 | 4,1 |
| GBT | 0,845 | 0,274 | 0,144 | 0,735 | 4,7 |

## Conclusiones para dirección

**¿Compensó la subida de precio?** Sí, en ingresos. El MRR pasó de 80.454 € (febrero) a 88.953 € (marzo), y el ARPU de 9,85 € a 10,67 €. El churn subió del 4,2 % habitual al 6,0 % en marzo, 6,3 % en abril y 5,7 % en mayo. Eso son unas **450 bajas extra** entre marzo y mayo, que a unos 10,6 € al mes suponen unos 4.700 € de MRR perdido. Es bastante menos que los más de 8.000 € ganados. En agosto el MRR es de 93.655 € y el churn ha vuelto al 4,8 %. La cifra de bajas extra es una estimación, porque supone un churn base del 4,2 %. Queda un riesgo de fondo: las bajas por precio son clientes que no volverán, y el crecimiento de altas lo paga la captación.

**¿Qué hacer con la lista de riesgo alto?** El 10 % con más riesgo son 843 clientes, que suman unos 8.200 € de MRR al mes. Con el modelo GBT, contactar a ese 10 % captura alrededor del 46 % de las bajas, con un lift de ×4,7. Propongo lo siguiente:
- Priorizar a quienes llevan días sin ver nada o tienen pagos fallidos, y contactarlos antes de fin de mes.
- Ofrecer a los impagos un reintento de cobro o un cambio de método de pago.
- Ofrecer al plan Estándar un descuento temporal o contenido personalizado.
- Medir el efecto con un grupo de control. Las probabilidades no están calibradas, así que los segmentos se definen por percentil.
