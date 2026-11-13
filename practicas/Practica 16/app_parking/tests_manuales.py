from tarificacion.calculos.cobro import calcular_importe
from plazas.modelos.plaza import Plaza
from plazas.servicios.gestor import GestorPlazas

assert calcular_importe("coche", 10) == 0.0
assert calcular_importe("coche", 61) == 4.0
assert calcular_importe("moto", 60) == 1.0
g = GestorPlazas([Plaza(1)])
p = g.buscar_libre("coche"); g.ocupar(p)
assert g.buscar_libre("coche") is None
print("Todas las pruebas manuales correctas")
