# Guion de la presentación · Práctica 23

Duración orientativa: unos 17 minutos más preguntas. Es el mismo texto que está en las notas del orador del .pptx. Dilo con tus palabras.

## Diapositiva 1 · Portada (20 s)

Hola, soy Rubén. Voy a contar cómo he convertido unos datos de ventas con errores en un informe en el que se puede confiar, usando Microsoft Fabric.

## Diapositiva 2 · El problema (1 min)

Parto de cuatro orígenes simulados: productos, que haría el papel del CRM; clientes, el del ERP; las tiendas; y las ventas, el del TPV o POS. Los datos los genero yo con un notebook y llevan errores a propósito: un producto repetido, campos vacíos y fechas en distintos formatos. En ventas llegan 1.225 líneas: 15 repetidas y 10 de prueba. Las válidas son 1.200. Si se suma tal cual no salta ningún error: la cifra simplemente está mal.

## Diapositiva 3 · Arquitectura medallion (1 min)

Uso la arquitectura medallion, que es como una cocina. En Bronze guardo los ingredientes tal como llegan. En Silver los limpio. En Gold los ordeno para que sea fácil usarlos. Y al final sirvo el plato: el modelo y el informe. He seguido el patrón 2: Bronze y Silver son Lakehouses, y Gold es un Warehouse, donde trabajo con SQL. Como el original no se toca, si me equivoco limpiando puedo repetir el proceso.

## Diapositiva 4 · Limpieza (1 min)

En Silver quito repetidos y pedidos de prueba, relleno los huecos y pongo las fechas con un mismo tipo. El ejemplo de la tabla es ilustrativo. También cambio el dinero de float a decimal. Float guarda aproximaciones y al sumar muchas líneas pueden aparecer errores de céntimos; decimal guarda los céntimos exactos.

## Diapositiva 5 · Modelo en estrella (1 min 30 s)

En Gold los datos forman una estrella. En el centro, las ventas; alrededor, producto, cliente, tienda y fecha. Cuatro ideas. Primera, el grain o nivel de detalle: cada fila es una línea de pedido. Segunda, las claves subrogadas: números propios del almacén que identifican cada ficha, sin depender del código de origen. Tercera, los miembros especiales: cada dimensión tiene una fila con clave menos uno, llamada Desconocido, para lo que no se pueda identificar. Y cuarta, la dimensión degenerada: el número de pedido se queda dentro de la tabla de ventas, sin tabla propia; para consultarlo hay una vista, Dim_Order.

## Diapositiva 6 · SCD 1 y SCD 2 (1 min 15 s)

Ana García vivía en Madrid y se muda a Zaragoza. Si solo cambio su ciudad, todas sus compras antiguas parecen hechas desde Zaragoza. Por eso en clientes uso SCD tipo 2: cierro la ficha antigua y creo una nueva. Cada compra se queda donde ocurrió, y con su código de cliente junto las dos. En productos uso SCD tipo 1: sobrescribo, porque ahí no necesito la historia.

## Diapositiva 7 · Role-playing y USERELATIONSHIP (1 min)

Hay un solo calendario, pero hace dos papeles: fecha de pedido y fecha de envío. Esto se llama dimensión role-playing. En el modelo la relación con la fecha de pedido está activa y la de envío está inactiva. Cuando quiero medir por fecha de envío, la medida usa USERELATIONSHIP, que activa esa segunda relación solo para ese cálculo.

## Diapositiva 8 · Direct Lake y el informe (1 min 15 s)

Encima del almacén está el modelo semántico, SM_Ventas, donde se definen las relaciones y las medidas. Usa Direct Lake: Power BI lee las tablas guardadas en OneLake sin mantener una copia importada. El resultado es este informe: alrededor de un millón y medio de euros, 3.609 unidades y 1.200 pedidos. Comprobé que las cifras coinciden en SQL y en el modelo.

## Diapositiva 9 · Pipeline (1 min)

El pipeline PL_Medallion lo ejecuta todo en orden. Primero los dos notebooks, Bronze y Silver. Después las dimensiones, producto y cliente, y solo entonces las ventas, porque necesitan las claves de las dimensiones. Luego el control de calidad, o quality gate. Si pasa, se actualiza el modelo y se avisa por correo y Teams. Si hay pedidos repetidos o más de un 1 % de filas sin identificar, el modelo no se actualiza.

## Diapositiva 10 · Errores 1 y 2 (1 min 15 s)

Primer error: el notebook decía que s_prod no estaba definido. Había ejecutado una celda sin ejecutar la que creaba esa variable en la misma sesión; se arregla ejecutando todo en orden. Segundo error: en la vista de clientes, el código C001, que es Ana, salía sin nombre ni ciudad, y sin ningún mensaje. Sus ventas apuntaban a la ficha antigua. La solución fue buscar la ficha actual por su código de cliente.

## Diapositiva 11 · Errores 3 y 4 (1 min 30 s)

Estos dos son los que más me enseñaron, porque no avisaban. En tiempo real, 216 de 900 ventas se quedaron sin importe, porque la columna solo admitía enteros. En una tabla nueva el importe admite decimales; la antigua conserva los huecos. Luego mi limpieza rechazó los 452 eventos: la fecha, la cantidad y el importe se habían guardado en columnas distintas de las que yo leía. Corregí las reglas. La captura muestra el resultado ya corregido. Lo que no se pudo convertir llegó vacío y con esta configuración no se puede recuperar.

## Diapositiva 12 · Extras (1 min 30 s)

Los extras. Probé el quality gate metiendo 20 filas erróneas: paró la carga y, por la rama de error, me llegó este correo. La revisión quedó registrada en la página de monitorización. Después borré las filas y volvieron las 1.200 ventas. También hice tres datamarts, como esquemas del Warehouse, para ventas, logística y clientes. Y tres roles de seguridad por filas, por región. Uno tiene un usuario asignado, pero no he comprobado el filtro, porque probar como rol no es compatible con el inicio de sesión único.

## Diapositiva 13 · Tiempo real y datos sucios (1 min 15 s)

Aquí las ventas llegan una a una. Un programa las simula, un panel las muestra y una alerta avisa cuando las ventas por minuto pasan de 5.000; me llegó el correo. Después envié 452 eventos con trampas. En el panel, que muestra los datos sin limpiar, aparece la tienda S99, que no existe, y códigos en minúsculas. Con las reglas de limpieza quedan 332 limpios, 32 eran repetidos y 88 se rechazan, cada uno con su motivo.

## Diapositiva 14 · Producción (1 min)

Para una empresa de verdad cambiaría varias cosas. Es una propuesta, no lo he implementado. Separaría tres entornos: uno para construir, otro para probar y otro para el uso real, y los cambios pasarían revisados. Daría solo los permisos imprescindibles, por grupos. Las claves irían en un almacén de secretos, nunca en el código. Los avisos llegarían a un equipo y vigilaría el coste.

## Diapositiva 15 · Cierre (40 s)

Me quedo con cuatro ideas. Que no salga un error no significa que el dato esté bien. Antes de sobrescribir algo hay que pensar si vamos a necesitar su historia. Guardar el original permite corregir. Y un control no vale nada hasta que lo has visto fallar. Muchas gracias; si tenéis preguntas, las contesto.

## Posibles preguntas

**¿Por qué tres capas y no limpiar directamente?**
Porque si la limpieza está mal puedo rehacerla desde el original, y cada capa se puede revisar por separado.

**¿Qué es Direct Lake?**
Una forma de que Power BI lea las tablas Delta guardadas en OneLake sin mantener una copia importada. El modelo se refresca al final de la carga.

**¿Por qué una sola venta errónea no para la carga?**
El umbral es el 1 %: una entre 1.200 es un 0,08 %. Los pedidos duplicados sí la paran.

**¿Por qué los datamarts no son datamarts de Power BI?**
Microsoft retiró su soporte; los hice como esquemas del Warehouse.

**¿Está probada la seguridad por filas?**
No. Los roles están creados y Region_Este tiene un usuario asignado, pero no he comprobado lo que ve. «Probar como rol» no es compatible con SSO. Falta validarlo entrando con un usuario que solo tenga permiso de lectura.

**¿El panel en directo muestra ya los datos limpios?**
No. Sigue leyendo la tabla original; la limpieza se consulta con VentasRT_Limpias() y VentasRT_Calidad().

**¿Se recuperan los importes escritos como texto?**
No en esta ejecución: llegaron vacíos a la tabla. Habría que poner el mapeo del destino todo en texto y volver a enviar.

**¿Diste permisos por esquema en los datamarts?**
No. La guía pide GRANT SELECT por esquema y no está aplicado. En producción daría lectura por esquema a grupos.
