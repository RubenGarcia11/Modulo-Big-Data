from etl.transformacion import parsear, es_valida, a_reserva

print(es_valida(parsear("R010,Eva Lara,costa azul,general,2,95.00,confirmada")))
print(es_valida(parsear("R011,Eva Lara,costa azul,general,2,95,50,confirmada")))
print(es_valida(parsear("R012,Eva Lara,costa azul,general,,95.00,confirmada")))
print(a_reserva(parsear("R013, Eva Lara ,COSTA AZUL,Socio,2,100.00,confirmada")).importe_total)

# R011 tiene el precio con coma decimal ("95,50"), así que al separar por comas sale con 8 campos.
# En el notebook original c[4]=2 y c[5]="95" eran convertibles sin error: la reserva pasaba la limpieza
# con precio 95.0 (en vez de 95.50) y estado "50". Habría sumado 2*95 + 2*2.50 = 195 € en lugar de
# 196 € (0,50 € menos por noche) sin avisar de nada. Aquí es_valida() exige exactamente 7 campos.
