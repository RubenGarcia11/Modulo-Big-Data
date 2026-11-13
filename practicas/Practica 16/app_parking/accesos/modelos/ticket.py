class Ticket:
    def __init__(self, matricula, plaza, minuto_entrada):
        self.matricula = matricula
        self.plaza = plaza
        self.minuto_entrada = minuto_entrada

    def minutos_estancia(self, minuto_salida):
        return minuto_salida - self.minuto_entrada

    def __repr__(self):
        return f"Ticket({self.matricula}, plaza {self.plaza.numero}, entrada {self.minuto_entrada})"


if __name__ == "__main__":
    from plazas.modelos.plaza import Plaza
    t = Ticket("1234-ABC", Plaza(1), 60)
    print(t, "estancia:", t.minutos_estancia(150), "min")
