import math
from tarificacion.tarifas.precios import precio_hora, MINUTOS_GRATIS


def calcular_importe(tipo, minutos):
    """Se cobra por horas completas o fraccionadas; los primeros minutos son gratis."""
    if minutos <= MINUTOS_GRATIS:
        return 0.0
    return round(math.ceil(minutos / 60) * precio_hora(tipo), 2)


if __name__ == "__main__":
    print(calcular_importe("coche", 5), calcular_importe("coche", 90), calcular_importe("electrico", 61))
