from plazas.modelos.plaza import Plaza, PlazaMoto, PlazaElectrica


class GestorPlazas:
    def __init__(self, plazas):
        self.plazas = list(plazas)

    def buscar_libre(self, tipo):
        return next((p for p in self.plazas if not p.ocupada and p.tipo == tipo), None)

    def ocupar(self, plaza):
        plaza.ocupada = True

    def liberar(self, plaza):
        plaza.ocupada = False

    def libres(self):
        return len([p for p in self.plazas if not p.ocupada])


if __name__ == "__main__":
    g = GestorPlazas([Plaza(1), PlazaMoto(2), PlazaElectrica(3)])
    p = g.buscar_libre("moto")
    g.ocupar(p)
    print("Plaza asignada:", p, "| libres:", g.libres())
