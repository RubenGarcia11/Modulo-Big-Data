# Laboratorio 13: Supervisar, solucionar problemas y optimizar cargas de trabajo en Azure Databricks

Guía: [13-monitor-troubleshoot-optimize-workloads-azure-databricks](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/13-monitor-troubleshoot-optimize-workloads-azure-databricks.html)

## Error: sin cuota de CPU para crear el clúster

El lab necesita un clúster clásico (`perf-lab`, single node, sin Photon). La cuenta de **Azure for Students** no tiene cuota de vCPU, por lo que no se puede crear: **Estimated available: 0, requested: 4**.

![Error de cuota de CPU](img/01-ERROR-CUOTA-CPU.jpg)
