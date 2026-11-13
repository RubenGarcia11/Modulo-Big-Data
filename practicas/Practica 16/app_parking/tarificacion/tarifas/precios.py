# Precio por hora (€) según el tipo de plaza
PRECIO_HORA = {"coche": 2.0, "moto": 1.0, "electrico": 2.5}
MINUTOS_GRATIS = 10


def precio_hora(tipo):
    return PRECIO_HORA[tipo]


if __name__ == "__main__":
    print(PRECIO_HORA, "| minutos gratis:", MINUTOS_GRATIS)
