from .config import ARCHIVO_SALIDA


class InformeHoteles:
    def __init__(self):
        self._reservas = []

    def cargar(self, reservas):
        self._reservas = list(reservas)

    def __len__(self):
        return len(self._reservas)

    def por_hotel(self):
        """{hotel: (noches, ingresos)} ordenado de mayor a menor ingreso."""
        acumulado = {}
        for r in self._reservas:
            noches, ingresos = acumulado.get(r.hotel, (0, 0))
            acumulado[r.hotel] = (noches + r.noches, round(ingresos + r.importe_total, 2))
        return dict(sorted(acumulado.items(), key=lambda kv: kv[1][1], reverse=True))

    def total(self):
        datos = self.por_hotel().values()
        return sum(n for n, _ in datos), round(sum(i for _, i in datos), 2)


def exportar_csv(informe, ruta=ARCHIVO_SALIDA):
    with open(ruta, "w", encoding="utf-8") as f:
        f.write("hotel,noches,ingresos\n")
        for hotel, (noches, ingresos) in informe.por_hotel().items():
            f.write(f"{hotel},{noches},{ingresos}\n")
    return ruta
