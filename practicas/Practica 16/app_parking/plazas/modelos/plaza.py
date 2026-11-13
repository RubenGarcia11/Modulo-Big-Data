class Plaza:
    tipo = "coche"

    def __init__(self, numero):
        self.numero = numero
        self.ocupada = False

    def __repr__(self):
        return f"{type(self).__name__}({self.numero}, ocupada={self.ocupada})"


class PlazaMoto(Plaza):
    tipo = "moto"


class PlazaElectrica(Plaza):
    tipo = "electrico"


if __name__ == "__main__":
    print([Plaza(1), PlazaMoto(2), PlazaElectrica(3)])
