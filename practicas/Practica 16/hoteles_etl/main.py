from etl import ejecutar_pipeline, exportar_csv

DATOS = """id,cliente,hotel,tipo,noches,precio_noche,estado
R001, Carmen Vidal ,costa azul,socio,3,95.00,confirmada
R002,Andrés Molina,SIERRA NEVADA,general,2,120.00,anulada
R003,Lucía Ferrer,Costa Azul,general,5,95.00,confirmada
R004,Raúl Ortega,centro histórico,socio,,80.00,confirmada
R005,Nuria Campos,Sierra Nevada,general,4,120.00,check-out
R006,Tomás Reyes,centro histórico,general,1,8O.00,confirmada
R007,Irene Navarro,Centro Histórico,socio,2,80.00,confirmada
R008,Óscar Prieto,sierra nevada,socio,3,120.00,ANULADA
R009,Paula Serrano,Sierra Nevada,general,2,135.50,confirmada"""


def mostrar_informe(resultado):
    informe = resultado["informe"]
    print("Reservas leídas:", resultado["leidas"])
    print("Reservas con errores:", resultado["errores"])
    print("Reservas anuladas:", resultado["anuladas"])
    print("Reservas válidas:", len(informe))
    print("Informe de ingresos por hotel:")
    for h, (n, t) in informe.por_hotel().items():
        print(f"  {h:<17}{n:>3} noches {t:>9.2f} €   media/noche {t/n:>7.2f} €")
    n_tot, t_tot = informe.total()
    print(f"  {'TOTAL':<17}{n_tot:>3} noches {t_tot:>9.2f} €")


def main():
    resultado = ejecutar_pipeline(DATOS)
    mostrar_informe(resultado)
    ruta = exportar_csv(resultado["informe"])
    print(f"Informe guardado en {ruta}")


if __name__ == "__main__":
    main()
