# ---------------------------------------------------------------------------
# 1. POR QUÉ CADA LÍNEA DE LA SALIDA ORIGINAL ES INCORRECTA
#
# Línea 1 y 2 ("Data Lake: ['Ana', 'Luis', 'Sara'] · 200 h" / "Churn ML: [...]"):
#   `miembros = []` es un atributo de CLASE mutable. `self.miembros.append(...)`
#   no crea un atributo nuevo: modifica la única lista que comparten todos los
#   equipos. Por eso los dos equipos muestran los tres miembros. Las horas sí
#   salen bien (200 y 60) porque `self.horas` se crea en __init__ (instancia).
#
# Línea 3 ("0 0"):
#   `self.equipos_creados += 1` equivale a `self.equipos_creados =
#   self.equipos_creados + 1`: lee el valor de la clase (0) y guarda el
#   resultado como atributo NUEVO de la instancia. El atributo de la clase
#   nunca cambia, y lo mismo ocurre con `horas_empresa`. Debería ser "2 260".
#
# Línea 4 ("True"):
#   `datos.miembros is ml.miembros` es True porque ambos nombres apuntan a la
#   misma lista de la clase. Debería ser False (una lista por equipo).
#
# Línea 5 (vars):
#   Aparece `equipos_creados` y `horas_empresa` pero falta `miembros`, y el
#   resultado no es el deseado (el diccionario debería tener solo datos
#   propios del objeto).
#
# 2. POR QUÉ vars(datos) CONTIENE equipos_creados Y horas_empresa
#   vars(objeto) muestra el __dict__ de la INSTANCIA, no el de la clase.
#   Esas claves están ahí precisamente por el error: `self.x += ...` ha
#   creado en la instancia atributos con el mismo nombre que los de la clase,
#   que "tapan" a los de la clase (el objeto los encuentra antes). Los
#   atributos de clase de verdad no aparecen en vars(objeto), solo en
#   vars(EquipoProyecto).
#
# 3. CORRECCIÓN
#   - `miembros` se crea en __init__ (atributo de instancia).
#   - Los contadores de la clase se modifican con `EquipoProyecto.contador`.
# ---------------------------------------------------------------------------


class EquipoProyecto:
    horas_empresa = 0
    equipos_creados = 0

    def __init__(self, nombre):
        self.nombre = nombre
        self.horas = 0
        self.miembros = []
        EquipoProyecto.equipos_creados += 1

    def incorporar(self, persona, horas):
        self.miembros.append(persona)
        self.horas += horas
        EquipoProyecto.horas_empresa += horas

    def __str__(self):
        return f"{self.nombre}: {self.miembros} · {self.horas} h"


datos = EquipoProyecto("Data Lake")
ml = EquipoProyecto("Churn ML")
datos.incorporar("Ana", 120)
datos.incorporar("Luis", 80)
ml.incorporar("Sara", 60)
print(datos)
print(ml)
print(EquipoProyecto.equipos_creados, EquipoProyecto.horas_empresa)
print(datos.miembros is ml.miembros)
print(vars(datos))
