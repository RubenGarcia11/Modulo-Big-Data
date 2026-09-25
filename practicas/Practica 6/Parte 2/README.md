# Práctica 6 - Parte 2: Azure Storage (DP-900)

## 1. Objetivos
- Aprovisionar una cuenta de almacenamiento (**Azure Storage Account**).
- Trabajar con **Azure Blob Storage** y carga de datos JSON.
- Actualizar el almacenamiento a **Azure Data Lake Storage Gen2** (*Hierarchical Namespace*).
- Configurar recursos compartidos de archivos con **Azure Files**.
- Realizar la limpieza de recursos.

---

## 2. Aprovisionamiento de Azure Storage Account

1. **Configuración básica**: Se crea la cuenta de almacenamiento `practica6ej2` dentro del grupo de recursos `practica06-2-alumno07` con rendimiento *Standard* y redundancia *LRS* (Locally-redundant storage).

   ![Configuración básica](./img/01-CREATE-STORAGE-ACCOUNT.png)

2. **Protección de datos**: Se deshabilitan las opciones de *Soft delete* para permitir la posterior migración a Data Lake Gen2 sin conflictos.

   ![Protección de datos](./img/02-DATA-PROTECTION.png)

3. **Despliegue**: Se valida la configuración y se completa el despliegue del recurso.

   ![Despliegue finalizado](./img/03-DEPLOYMENT.png)

---

## 3. Azure Blob Storage

1. **Creación del contenedor**: Se crea un contenedor privado denominado `data`.

   ![Creación del contenedor](./img/04-CONTAINTER-CREATION.png)

2. **Storage Browser**: Se accede a la herramienta integrada para gestionar los objetos del contenedor.

   ![Navegación en Storage Browser](./img/05-STORAGE-BROWSER.png)

3. **Carga de datos**: Se suben los archivos semiestructurados `product1.json` y `product2.json`.

   ![Carga de archivos JSON](./img/06-UPLOAD.png)

---

## 4. Azure Data Lake Storage Gen2

1. **Habilitación de Hierarchical Namespace (HNS)**: Se ejecuta la actualización de la cuenta para estructurar el almacenamiento en directorios y habilitar capacidades analíticas de Big Data.

   ![Actualización a Data Lake Gen2](./img/07-UPGRADE-GEN2.png)

2. **Finalización de la migración**: Se confirma la activación de HNS sin pérdida de datos.

   ![Migración completada](./img/08-UPGRADE-COMPLETE.png)

3. **Verificación de estructura**: El contenedor ahora soporta jerarquía de carpetas y permisos ACL avanzados.

   ![Revisión de Data Lake Gen2](./img/09-STORAGE-REVIEW.png)

---

## 5. Azure Files

1. **Creación de File Share**: Se configura un recurso compartido de archivos denominado `files` accesible mediante protocolo SMB.

   ![Configuración del File Share](./img/10-CFS.png)

2. **Opciones de Backup**: Se revisa la integración con directivas de respaldo y copias de seguridad.

   ![Configuración de Backup](./img/11-BACKUP.png)

3. **Revisión y creación**: Se valida y despliega el recurso compartido.

   ![Revisión y creación de Azure Files](./img/12-REVIEWCREATE.png)

---

## 6. Limpieza de Recursos

Para evitar costes innecesarios, se procede a la eliminación del recurso (`practica6ej2`) y del grupo de recursos `practica06-2-alumno07`.

![Eliminación de recursos](./img/13-DELETE.png)

---

## 7. Conclusiones
- **Blob Storage** resulta ideal para datos planos no estructurados y ficheros semiestructurados (JSON).
- **Data Lake Storage Gen2** añade organización jerárquica por carpetas y control de accesos POSIX, esencial para análisis de Big Data.
- **Azure Files** permite disponer de almacenamiento compartido en red totalmente gestionado mediante SMB.
- La gestión y eliminación de recursos es clave para el control de costes en la nube.
