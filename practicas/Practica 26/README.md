# Práctica 26 · Dengeki Senmetsusen

Lakehouse Medallion, Power BI y Machine Learning con PySpark sobre los datos sintéticos de NébulaPlay.

## Contenido

| Entregable | Ubicación |
| --- | --- |
| Notebooks ejecutados (01–06 y comprobación 07) | `notebooks/nebulaplay/` |
| Dashboard de Power BI y capturas de sus 3 páginas | `dashboard/` |
| Gráficos (8) | `datos/nebulaplay/figuras/` |
| Métricas y modelo GBT | `datos/nebulaplay/modelos/` |
| Tablas exportadas para Power BI (8 CSV) | `datos/nebulaplay/powerbi/` |

El catálogo tiene 6 tablas en Bronze, 7 en Silver, 7 en Gold y 4 en ML.

## Ejecución

Los notebooks se ejecutan en orden, del 01 al 07. El warehouse, el metastore y la carpeta `raw` no se incluyen porque se regeneran al ejecutarlos. Antes hay que ajustar la variable `BASE` de cada notebook a la ruta local de `datos/nebulaplay`.

## Diferencias con el enunciado

- Se ha usado PySpark 4.1.4 en modo `local[*]` con un metastore Hive (Derby) local, en lugar del clúster Docker de 5 contenedores.
- Spark necesita Java 17 o 21; se ha usado el 21.
- Filas de Bronze y Silver, informe de calidad, tasas de las fotos mensuales (6,54 / 5,84 / 4,89 / 4,87 / 4,88 %) y AUC-ROC coinciden con lo esperado. El GBT elegido es `maxDepth=3, maxIter=80` (el enunciado obtiene 40) por la aleatoriedad de la validación.

## Métricas (test fuera de tiempo, julio de 2026)

| Modelo | AUC-ROC | AUC-PR | Precisión | Recall | Lift top 10 % |
| --- | --- | --- | --- | --- | --- |
| Regresión logística | 0,821 | 0,215 | 0,122 | 0,780 | 4,1 |
| GBT | 0,845 | 0,274 | 0,144 | 0,735 | 4,7 |

## Conclusiones para dirección

**¿Compensó la subida de precio?** Sí, en ingresos. El MRR pasó de 80.454 € (febrero) a 88.953 € (marzo), y el ARPU de 9,85 € a 10,67 €. El churn subió del 4,2 % habitual al 6,0 % en marzo, 6,3 % en abril y 5,7 % en mayo. Son unas **450 bajas extra** entre marzo y mayo, que a unos 10,6 € al mes suponen unos 4.700 € de MRR perdido, bastante menos que los más de 8.000 € ganados. En agosto el MRR es de 93.655 € y el churn ha vuelto al 4,8 %. La cifra de bajas extra es una estimación que supone un churn base del 4,2 %. Queda un riesgo de fondo: quienes se van por precio difícilmente volverán, y el crecimiento depende de la captación.

**¿Qué hacer con la lista de riesgo alto?** El 10 % con más riesgo son 843 clientes, que suman unos 8.200 € de MRR al mes. En el test, contactar al 10 % con más riesgo según el GBT captura alrededor del 46 % de las bajas (lift ×4,7). Propuesta:

- Priorizar a quienes llevan días sin ver nada o tienen pagos fallidos, y contactarlos antes de fin de mes.
- Ofrecer a los impagos un reintento de cobro o un cambio de método de pago.
- Ofrecer al plan Estándar un descuento temporal o contenido personalizado.
- Medir el efecto con un grupo de control. Las probabilidades no están calibradas, así que los segmentos se definen por percentil.
