#Ejercicio 1 . Tomando como referencia el ejemplo anterior crear una Superclase llamada Vehículo con sus respectivos 
# atributos comunes. Luego crear al menos tres subclases (con sus atributos adicionales) del tipo: Coche, Moto, Camión, Autobús. 
# Crear por lo menos un objeto de cada subclase y muestra en pantalla los resultados.

class Vehiculo:
    def __init__(self, marca, modelo, anio, color):
        self.marca = marca
        self.modelo = modelo
        self.anio = anio
        self.color = color

    def __str__(self):
        return f"MARCA\t\t {self.marca}\n" \
               f"MODELO\t\t {self.modelo}\n" \
               f"AÑO\t\t {self.anio}\n" \
               f"COLOR\t\t {self.color}\n"


class Coche(Vehiculo):
    def __init__(self, marca, modelo, anio, color, puertas, combustible):
        Vehiculo.__init__(self, marca, modelo, anio, color)
        self.puertas = puertas
        self.combustible = combustible

    def __str__(self):
        return Vehiculo.__str__(self) + \
               f"PUERTAS\t\t {self.puertas}\n" \
               f"COMBUSTIBLE\t {self.combustible}\n"


class Moto(Vehiculo):
    def __init__(self, marca, modelo, anio, color, cilindrada, tipo):
        Vehiculo.__init__(self, marca, modelo, anio, color)
        self.cilindrada = cilindrada
        self.tipo = tipo

    def __str__(self):
        return Vehiculo.__str__(self) + \
               f"CILINDRADA\t {self.cilindrada} cc\n" \
               f"TIPO\t\t {self.tipo}\n"


class Camion(Vehiculo):
    def __init__(self, marca, modelo, anio, color, carga_maxima, ejes):
        Vehiculo.__init__(self, marca, modelo, anio, color)
        self.carga_maxima = carga_maxima
        self.ejes = ejes

    def __str__(self):
        return Vehiculo.__str__(self) + \
               f"CARGA MÁXIMA\t {self.carga_maxima} kg\n" \
               f"EJES\t\t {self.ejes}\n"


class Autobus(Vehiculo):
    def __init__(self, marca, modelo, anio, color, plazas, linea):
        Vehiculo.__init__(self, marca, modelo, anio, color)
        self.plazas = plazas
        self.linea = linea

    def __str__(self):
        return Vehiculo.__str__(self) + \
               f"PLAZAS\t\t {self.plazas}\n" \
               f"LÍNEA\t\t {self.linea}\n"


coche = Coche("Seat", "Ibiza", 2020, "Rojo", 5, "Gasolina")
moto = Moto("Yamaha", "MT-07", 2022, "Negro", 689, "Naked")
camion = Camion("Volvo", "FH16", 2019, "Blanco", 18000, 3)
autobus = Autobus("Mercedes", "Citaro", 2021, "Azul", 60, "Línea 27")

for v in (coche, moto, camion, autobus):
    print(f"--- {type(v).__name__} ---")
    print(v)
