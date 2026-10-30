# Laboratorio IA con Terraform + Docker

Levanta un contenedor de JupyterLab (`jupyter/datascience-notebook`) en local usando Terraform y el provider de Docker.

## Requisitos

- Terraform
- Docker en ejecución

## Qué crea `main.tf`

| Recurso | Descripción |
|---|---|
| `docker_image.jupyter` | Descarga la imagen `jupyter/datascience-notebook:latest` |
| `docker_container.jupyter` | Contenedor `laboratorio_ia`, puerto `8888` expuesto en el host |

## Uso

### 1. Desplegar

```bash
terraform init
terraform apply
```

Terraform muestra el plan (`Plan: 1 to add, 0 to change, 0 to destroy`) y pide confirmación: escribe `yes`.

![terraform apply](img/Captura%20de%20pantalla%202026-10-30%20a%20las%209.18.43.png)

Al terminar aparece `Apply complete! Resources: 1 added, 0 changed, 0 destroyed.`

### 2. Acceder a JupyterLab

Abre <http://localhost:8888> en el navegador. Se muestra el launcher con kernels de Python, Julia y R.

![JupyterLab](img/Captura%20de%20pantalla%202026-10-30%20a%20las%209.19.15.png)

### 3. Destruir

```bash
terraform destroy
```

Terraform lista los recursos que se eliminarán (el contenedor `laboratorio_ia`) y pide confirmación.

![terraform destroy](img/Captura%20de%20pantalla%202026-10-30%20a%20las%209.23.32.png)
