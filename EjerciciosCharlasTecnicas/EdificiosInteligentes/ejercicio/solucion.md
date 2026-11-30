# Solución

## Parte 1. Fallos en los datos

1. Hay **18.048 lecturas** que cubren **21 días**.
2. El sensor de CO₂ de **Oficinas** se quedó atascado en **455 ppm** el **14/04/2026**, de **08:00 a 16:55**.
3. La climatización quedó bloqueada en ON en dos zonas:
   - **Aula**: del **18/04 a las 00:00** al **19/04 a las 23:55**.
   - **Recepción**: del **11/04 a las 19:00** al **12/04 a las 06:55**.
4. El derroche detectado es de unos **65,8 kWh**, el **6,2 %** del consumo total.

## Parte 2. Configuración y resultados

| Comando | Energía (kWh) | Horas con CO₂ alto | Horas fuera de confort |
|---|---:|---:|---:|
| Sin opciones (consigna 22 °C) | 283,9 | 0,2 | 2,5 |
| `--consigna 20` | 269,7 | 0,2 | 3,5 |
| `--co2-on 1100 --co2-off 900` | 266,0 | 42,9 | 2,5 |

5. Al bajar la consigna de 22 a 20 °C se ahorran **14,2 kWh** (aproximadamente un **5 %**). A cambio, las horas ocupadas fuera del rango de confort aumentan de **2,5 a 3,5**.
6. Retrasar la ventilación reduce el consumo, pero las horas con CO₂ por encima de 1.000 ppm suben de **0,2 a 42,9**. Ese deterioro de la calidad del aire hace que no sea una buena opción.

### Reto extra

- Con consigna de **24 °C**: **302,9 kWh** y **1,5 h** fuera de confort.
- Con consigna de **18 °C**: **266,0 kWh** y **6,5 h** fuera de confort.

En estas simulaciones, una consigna más baja reduce la energía pero empeora el confort; una más alta mejora el confort, pero consume más. La opción adecuada depende del equilibrio deseado entre ambos.
