# Laboratorio 0: Configuración del entorno Azure Databricks

**Objetivo:** Provisionar un workspace de Azure Databricks Premium mediante Azure Cloud Shell (sin instalar nada en local) y comprobar que se puede acceder a él.

Guía original: [00-setup](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/00-setup.html)

---

## 1. Abrir Azure Cloud Shell

Se accede al portal de Azure (`https://portal.azure.com`) y se abre Cloud Shell desde la barra superior, eligiendo **Bash**.

![Bienvenida a Azure Cloud Shell](img/01-CLOUDSHELL-BIENVENIDA.png)

En el primer uso se elige **No storage account required**, se selecciona la suscripción (*Azure for Students*) y se pulsa **Apply**.

![Selección de suscripción en Cloud Shell](img/02-CLOUDSHELL-SUBSCRIPCION.png)

---

## 2. Ejecutar el script de aprovisionamiento

Con el prompt de Bash listo, se descarga y ejecuta el script de setup (tarda unos 5 minutos):

```bash
curl -sL https://raw.githubusercontent.com/MicrosoftLearning/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/refs/heads/main/Instructions/Labs/00-setup.sh | bash
```

El script crea el grupo de recursos `rg-dp750` y el workspace `adb-dp750` en una región aleatoria (en este caso, **France Central**).

---

## 3. Verificar el workspace

En el portal, buscando **Azure Databricks**, aparece el workspace `adb-dp750` dentro del grupo de recursos `rg-dp750`.

![Workspace adb-dp750 en Azure Databricks](img/03-WORKSPACE-ADB-DP750.png)

Al seleccionarlo y pulsar **Launch workspace** se abre la interfaz de Databricks en una nueva pestaña, confirmando que el entorno está listo.

![Página de inicio de Databricks](img/04-DATABRICKS-HOME.png)

---

## Notas

- Anotar el nombre del grupo de recursos **`rg-dp750`**: se necesitará para eliminar los recursos al terminar el curso y evitar costes.
