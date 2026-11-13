from .config import ESTADO_ANULADA
from .modelos import Reserva

NUM_CAMPOS = 7


def parsear(linea):
    return [x.strip() for x in linea.split(",")]


def es_valida(campos):
    if len(campos) != NUM_CAMPOS:
        return False
    try:
        int(campos[4])
        float(campos[5])
    except ValueError:
        return False
    return True


def a_reserva(campos):
    return Reserva(campos[0], campos[1].title(), campos[2].title(), campos[3].lower(),
                   int(campos[4]), float(campos[5]), campos[6].lower())


def transformar(lineas):
    """Devuelve (reservas activas, ids con errores, ids anulados)."""
    campos = list(map(parsear, lineas))
    validos = list(filter(lambda c: es_valida(c), campos))
    errores = [c[0] for c in campos if not es_valida(c)]
    reservas = list(map(a_reserva, validos))
    anuladas = [r.id_reserva for r in reservas if r.estado == ESTADO_ANULADA]
    activas = list(filter(lambda r: r.estado != ESTADO_ANULADA, reservas))
    return activas, errores, anuladas
