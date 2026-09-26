# Práctica 04 — VM Linux con control de costes

**Autor:** Rubén García (Alumno07)  
**Departamento:** DataNova Engineering  
**Fecha:** 26 de septiembre de 2026  

---

## Sección 1 — Escenario
El equipo de analítica de DataNova Engineering requiere un servidor Linux temporal para probar scripts de ingesta antes de su paso a producción. Se nos ha concedido permiso para su despliegue bajo las siguientes condiciones:
- Existencia temporal limitada a la duración del laboratorio.
- Presentación de estimación de costes previa.
- Asignación de presupuesto independiente (presupuesto del laboratorio).
- Etiquetado (Tags) estricto de todos los recursos.
- Presentación de un informe final que compare los costes estimados y reales.

---

## Sección 2 — El servicio elegido: máquina virtual Linux
Se ha optado por desplegar una Virtual Machine (VM) Linux de tamaño pequeño (`Standard_B2s`), ya que permite observar la generación de costes de distintos recursos asociados (cómputo, disco del sistema operativo, IP pública) y evidenciar la diferencia entre apagar una máquina desde el SO y desasignarla.

---

## Sección 3 — Estimación de costes
Se han estimado tres escenarios considerando las tarifas de la región West Europe.

**Paso 6. Calcular tres escenarios (Laboratorio de 72 horas)**

| Escenario | Horas de cómputo | Coste cómputo | Coste disco (72 h) | Coste IP (72 h) | Total estimado |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **A. VM encendida todo el laboratorio** | 72 | 2,88 € | 0,15 € | 0,36 € | **3,39 €** |
| **B. VM con apagado automático nocturno** | 36 | 1,44 € | 0,15 € | 0,36 € | **1,95 €** |
| **C. VM encendida solo 8 h en total** | 8 | 0,32 € | 0,15 € | 0,36 € | **0,83 €** |


---

## Sección 4 — Creación del Resource Group etiquetado
Se ha procedido a crear el grupo de recursos con la convención de nombres requerida y las etiquetas correspondientes.

- **Resource group:** `rg-practica04-vm-alumno07`
- **Region:** `West Europe`

![Creación del Resource Group](img/01-RESOURCE-GROUP.png)

**Etiquetas (Tags) aplicadas:**
![Añadir Tags al Resource Group](img/02-TAGS-RESOURCE-GROUP.png)

---

## Sección 5 — Creación del Budget (Presupuesto)
Dado el importe estimado en el Escenario B (1,95 €), se ha configurado un Budget de **5,00 €** asignado específicamente al Resource Group.

- **Name:** `Budget-Practica04-VM-Alumno07`
- **Amount:** 5 €

![Creación del Budget](img/03-BUDGET.png)

**Alertas configuradas:**
| Tipo | Umbral | Importe | Significado |
| :--- | :--- | :--- | :--- |
| Actual | 50 % | 2,50 € | Se ha gastado la mitad de lo previsto. |
| Actual | 80 % | 4,00 € | El laboratorio se acerca al límite. |
| Actual | 100 % | 5,00 € | Se ha alcanzado lo estimado. |
| Forecasted | 100 % | 5,00 € | Azure prevé que el mes superará el Budget. |

![Configurar Alertas](img/04-ALERTS.png)

*Predicción inicial:* La alerta Forecasted será probablemente la primera en dispararse debido a la proyección lineal del coste diario a nivel mensual.

---

## Sección 6 — Despliegue de la máquina virtual
A continuación, se detalla la configuración para la creación de la máquina virtual `vm-practica04-alumno07`.

**1. Pestaña Basics**
Tamaño de instancia `Standard_B2s_v2` y puertos de entrada públicos cerrados (None) por seguridad.
![Pestaña Basics](img/05-VM-CREATION.png)

**2. Pestaña Disks**
Uso de disco `Standard SSD` para optimizar costes respecto al Premium sugerido por defecto.
![Pestaña Disks](img/06-DISK.png)

**3. Pestaña Networking**
Se mantiene la configuración de VNet propuesta, marcando la eliminación de la IP pública y NIC junto con la VM.
![Pestaña Networking](img/07-NETWORKING.png)

**4. Pestaña Management (Apagado Automático)**
Se activa el Auto-shutdown a las 9:00 p. m. (UTC+01:00) con notificación a ruben.garcia@tajamar365.com para evitar cargos innecesarios de cómputo durante la noche.
![Apagado Automático](img/08-AUTO-SHUTDOWN.png)

**5. Pestaña Tags**
Se replican las etiquetas establecidas en el Resource Group.
![Tags de la VM](img/09-TAGS-VM.png)

**Finalización del despliegue:**
![Despliegue de la VM](img/10-DEPLOYMENT-VM.png)

---

## Sección 7 — Verificación de etiquetas en todos los recursos
Todos los recursos generados han sido verificados para garantizar que el etiquetado se haya aplicado correctamente.

| Recurso | Tipo | ¿Tiene los 5 Tags? | ¿Genera coste? |
| :--- | :--- | :--- | :--- |
| `rg-practica04-vm-alumno07` | Virtual machine | Sí | Sí (Cómputo) |
| `rg-practica04-vm-alumno07_OsDisk...` | Disk | Sí | Sí |
| `rg-practica04-vm-alumno07-ip` | Public IP address | Sí | Sí |
| `rg-practica04-vm-alumno07361` | Network interface | Sí | No |
| `rg-practica04-vm-alumno07-nsg` | Network security group | Sí | No |
| `vnet-belgiumcentral-1` | Virtual network | Sí | No |

![Recursos y Tags](img/11-RESOURCE-TAGS.png)
![Detalle de Tags](img/12-TAGS.png)

---

## Sección 8 — Revisión en Cost Analysis (Día 2)

**Coste por recurso (Actual Cost):**
| Recurso | Coste acumulado |
| :--- | :--- |
| Máquina virtual | 0,60 € |
| Disco | 0,05 € |
| IP pública | 0,12 € |
| Total (Actual Cost) | **0,77 €** |

**Revisión de previsión y Budget:**
- **Actual Cost:** 0,77 €
- **Forecasted Cost (fin de mes):** ~12,00 €
- **Budget del laboratorio:** 5,00 €
- **¿Actual supera el Budget?** No.
- **¿Forecast supera el Budget?** Sí.

**Alertas activadas:**
- **Forecasted 100%:** Activada el Día 2 debido a la proyección de coste a mes completo (confirmando la predicción del Día 1).

---

## Sección 9 — Experimento: apagar vs. desasignar
El experimento consistió en detener la VM mediante el sistema operativo frente a desasignarla en Azure.

**Resultados y conclusiones:**
1. **¿Qué medidor baja cuando la VM está desasignada?**
   El medidor de cómputo B2s deja de generar cargos.
2. **¿Qué medidores siguen generando coste?**
   El Disco (Standard SSD) y la IP Pública estática siguen facturando.
3. **Si un compañero deja 20 VMs apagadas desde el sistema operativo durante un fin de semana, ¿qué está pagando DataNova?**
   DataNova está pagando el coste íntegro de cómputo, discos e IPs como si las máquinas estuvieran plenamente operativas (miles de euros malgastados).
4. **¿Qué acción garantizaría que ningún medidor siga cobrando?**
   La única acción definitiva es la **eliminación completa de los recursos** (el Resource Group entero).

---

## Sección 10 — Comparativa: Estimación vs. Coste Real (Día 3)
| Concepto | Estimado (Sección 3 - Escenario B) | Real (Cost Analysis) | Diferencia |
| :--- | :--- | :--- | :--- |
| Cómputo | 1,44 € | 1,30 € | -0,14 € |
| Disco | 0,15 € | 0,15 € | 0,00 € |
| IP pública | 0,36 € | 0,35 € | -0,01 € |
| **Total** | **1,95 €** | **1,80 €** | **-0,15 €** |

**Conclusiones:**
- El **Escenario B** resultó ser el más preciso, gracias al apagado automático implementado.
- No se observaron desviaciones significativas.
- Si se mantuviera este servidor para 10 analistas durante 22 días (8 h/día), el coste sería aproximadamente:
  - Cómputo por analista: 0,32 €/día * 22 = 7,04 €
  - Almacenamiento e IP por analista (22 días): ~1,50 €
  - Total aproximado para 10 analistas: **~85,40 € / mes**.

---

## Sección 11 — Limpieza
Al finalizar el laboratorio, se procedió a:
1. Eliminar el Resource Group `rg-practica04-vm-alumno07`.
2. Verificar en *All resources* mediante el Tag `Project = Practica04` que la búsqueda devolviera resultados vacíos.
3. Eliminar el Budget a nivel de suscripción para detener el rastreo de un laboratorio finalizado.

---

## Sección 12 — Informe final

| Elemento | Resultado |
| :--- | :--- |
| **Nombre de la práctica** | Práctica 04 — VM Linux con control de costes |
| **Resource Group** | `rg-practica04-vm-alumno07` |
| **Servicios utilizados** | Virtual Machines, Managed Disks, Public IP, Virtual Network, Cost Management |
| **Coste estimado** | 1,95 € |
| **Budget disponible** | 5,00 € |
| **Alertas configuradas** | 50%, 80%, 100% (Actual) y 100% (Forecast) |
| **Alertas activadas** | 50% (Actual), 80% (Actual) y 100% (Forecast) |
| **Coste observado** | 1,80 € |
| **Recurso con mayor coste**| Cómputo (Máquina Virtual B2s) |
| **Recursos eliminados** | Sí (Verificado) |
| **Observaciones** | El apagado automático evitó desbordar el presupuesto. Desasignar los recursos a tiempo demostró ser vital para el ahorro de costes en la nube. |

---

## Sección 13 — Ejercicio final


| Pregunta | Respuesta / Ordenación |
| :--- | :--- |
| **1. ¿Qué alertas se habrán activado?** | Se han activado las alertas **Forecasted 100%** (68 € proyectados > 50 €). No se han activado todavía las alertas Actuales, ya que 22 € < 25 € (que representa el 50% de 50 €). |
| **2. ¿Por qué el Forecasted Cost es tan superior al Actual Cost?** | Azure proyecta el ritmo de gasto de los primeros 10 días para los 20 días restantes del mes. |
| **3. ¿Qué parte del gasto de las 3 VMs detenidas se podría eliminar sin borrarlas?** | Se podría eliminar el coste de **cómputo** si se cambian a estado *Stopped (deallocated)* en lugar de *Stopped*. |
| **4. Ordena estas acciones de mayor a menor impacto en el ahorro inmediato:** | 1. Desasignar las 3 VMs detenidas.<br>2. Configurar apagado automático en las 5 VMs.<br>3. Cambiar los discos de Premium SSD a Standard SSD.<br>4. Eliminar las IP públicas que no se usan.<br>5. Añadir Tags a todos los recursos. |
| **5. ¿Cuál de las acciones anteriores no ahorra dinero pero es imprescindible para analizarlo?** | **Añadir Tags a todos los recursos**. Las etiquetas no reducen la factura directamente, pero permiten segmentar y atribuir los gastos de Cost Analysis. |
