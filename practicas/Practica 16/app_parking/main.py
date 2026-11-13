from plazas.modelos.plaza import Plaza, PlazaMoto, PlazaElectrica
from plazas.servicios.gestor import GestorPlazas
from accesos.registro.control import ControlAcceso


def main():
    gestor = GestorPlazas([Plaza(1), Plaza(2), PlazaMoto(3), PlazaElectrica(4)])
    control = ControlAcceso(gestor)

    for matricula, tipo, minuto in [("1111-AAA", "coche", 0), ("2222-BBB", "moto", 5), ("3333-CCC", "electrico", 10)]:
        print("Entrada:", control.entrada(matricula, tipo, minuto))
    print("Plazas libres:", gestor.libres())

    for matricula, minuto in [("1111-AAA", 130), ("2222-BBB", 12), ("3333-CCC", 70)]:
        print(f"Salida {matricula}: {control.salida(matricula, minuto)} €")
    print("Plazas libres:", gestor.libres())


if __name__ == "__main__":
    main()
