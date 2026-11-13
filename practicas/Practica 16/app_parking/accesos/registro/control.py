from accesos.modelos.ticket import Ticket
from tarificacion.calculos.cobro import calcular_importe


class ControlAcceso:
    def __init__(self, gestor):
        self.gestor = gestor
        self.activos = {}

    def entrada(self, matricula, tipo, minuto):
        plaza = self.gestor.buscar_libre(tipo)
        if plaza is None:
            return None
        self.gestor.ocupar(plaza)
        self.activos[matricula] = Ticket(matricula, plaza, minuto)
        return self.activos[matricula]

    def salida(self, matricula, minuto):
        ticket = self.activos.pop(matricula)
        self.gestor.liberar(ticket.plaza)
        return calcular_importe(ticket.plaza.tipo, ticket.minutos_estancia(minuto))


if __name__ == "__main__":
    from plazas.modelos.plaza import Plaza
    from plazas.servicios.gestor import GestorPlazas
    c = ControlAcceso(GestorPlazas([Plaza(1)]))
    print(c.entrada("1234-ABC", "coche", 0))
    print("Importe:", c.salida("1234-ABC", 90), "€")
