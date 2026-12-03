#!/usr/bin/env python3
"""Genera todo el contenido de esta carpeta (solo librería estándar):
  datos/*.csv          las 4 tablas Gold
  sql/*.sql            creación de esas tablas en Databricks SQL y comprobaciones
  1_sin_azure/         proyecto Power BI con los datos incrustados
  2_con_databricks/    proyecto Power BI conectado a un SQL Warehouse
Reproduce en Python puro el pipeline PySpark (semilla 42) de notebooks_serverless_python/."""
import csv, json, os, random, shutil
from collections import defaultdict
from decimal import Decimal, ROUND_HALF_UP

BASE = os.path.dirname(os.path.abspath(__file__))
CATALOGO, ESQUEMA = "databricks_techventas_pbi", "gold"
HOST = "adb-XXXXXXXXXXXXXXXX.XX.azuredatabricks.net"   # <- cambiar en Power BI Desktop (parámetros)
HTTP = "/sql/1.0/warehouses/XXXXXXXXXXXXXXXX"          # <- cambiar en Power BI Desktop (parámetros)

# ---------------- Datos: Bronze -> Silver -> Gold ----------------
def generar():
    rnd = random.Random(42)  # semilla fija → resultados reproducibles

    nombresLista = ["Ana García","Carlos López","María Martínez","José Rodríguez",
      "Laura Sánchez","Miguel González","Carmen Pérez","Antonio Fernández",
      "Isabel Jiménez","Francisco Álvarez","Elena Díaz","Manuel Moreno",
      "Pilar Ruiz","David Herrera","Rosa Romero","Javier Navarro",
      "Lucia Torres","Pablo Domínguez","Marta Vázquez","Sergio Ramos"]
    ciudadesLista  = ["Madrid","Barcelona","Valencia","Sevilla","Bilbao",
                      "Zaragoza","Málaga","Murcia","Alicante","Valladolid"]
    segmentosLista = ["Premium","Estándar","Básico"]

    clientes = []
    for i in range(1, 101):
        mes = f"{1 + rnd.randrange(12):02d}"
        dia = f"{1 + rnd.randrange(28):02d}"
        clientes.append((i, rnd.choice(nombresLista), rnd.choice(ciudadesLista),
                         rnd.choice(segmentosLista), 20 + rnd.randrange(50),
                         f"2023-{mes}-{dia}", rnd.random() > 0.1))



    catalogo = {
      "Electrónica": [("Smartphone Samsung Galaxy A54", 349.99), ("Auriculares Sony WH-1000XM5", 279.99),
                      ("Tablet iPad Air", 699.99), ("Smartwatch Garmin Venu 2", 299.99), ("Portátil Lenovo IdeaPad", 549.99)],
      "Hogar":       [("Robot aspirador iRobot Roomba", 299.99), ("Cafetera DeLonghi Magnifica", 449.99),
                      ("Freidora de Aire Philips", 89.99), ("Purificador de Aire Dyson", 499.99), ("Robot de Cocina Thermomix TM6", 1299.99)],
      "Deportes":    [("Bicicleta Estática Domyos", 299.99), ("Mancuernas Ajustables 20kg", 79.99),
                      ("Esterilla de Yoga Premium", 39.99), ("Zapatillas Running Nike", 119.99), ("Casco Ciclismo Scott Supra", 89.99)],
      "Moda":        [("Chaqueta The North Face", 179.99), ("Mochila Samsonite Guardit", 89.99),
                      ("Gafas Ray-Ban Aviator", 149.99), ("Reloj Casio G-Shock", 109.99), ("Bolso Loewe Puzzle Mini", 1450.00)],
    }
    productos, idProd = [], 1
    for cat in sorted(catalogo):
        for nombre, precio in catalogo[cat]:
            productos.append((idProd, nombre, cat, precio, 10 + rnd.randrange(490), f"Proveedor_{rnd.randrange(10)+1}"))
            idProd += 1



    canales = ["Web","App Móvil","Tienda Física","Teléfono"]
    estados = ["Completado","Completado","Completado","Devuelto","Pendiente"]

    ventas = []
    for i in range(1, 2001):
        mes, dia = 1 + rnd.randrange(12), 1 + rnd.randrange(28)
        fecha = f"{dia:02d}/{mes:02d}/2024" if rnd.random() < 0.05 else f"2024-{mes:02d}-{dia:02d}"
        clienteId = "NULL"   if rnd.random() < 0.03 else str(1 + rnd.randrange(100))
        cantidad  = "-1"     if rnd.random() < 0.02 else str(1 + rnd.randrange(5))
        precio    = "-99.99" if rnd.random() < 0.02 else f"{10.0 + rnd.random() * 1290.0:.2f}"
        ventaId   = f"V{i-1}" if rnd.random() < 0.02 else f"V{i}"
        ventas.append((ventaId, fecha, clienteId, str(1 + rnd.randrange(20)), cantidad, precio,
                       f"{float(rnd.randrange(31)):.2f}", rnd.choice(canales), rnd.choice(estados)))
    return clientes, productos, ventas

def r2(x): return float(Decimal(repr(x)).quantize(Decimal("0.01"), ROUND_HALF_UP))

def gold():
    clientes, productos, ventas = generar()
    cli = {c[0]: c for c in clientes}
    pro = {p[0]: p for p in productos}
    vistos, filas = set(), []
    for vid, fecha, cid, pid, cant, precio, desc, canal, estado in ventas:
        if cid == "NULL" or int(cant) <= 0 or float(precio) <= 0 or vid in vistos:
            continue
        vistos.add(vid)
        mes = int(fecha.split("/")[1] if "/" in fecha else fecha.split("-")[1])
        bruto = r2(int(cant) * float(precio))
        neto = r2(bruto - r2(bruto * float(desc) / 100.0))
        if estado != "Completado":
            continue
        c, p = cli[int(cid)], pro[int(pid)]
        filas.append(dict(anyo=2024, mes=mes, trimestre=(mes - 1) // 3 + 1, cliente=c[1], ciudad=c[2], segmento=c[3],
                          producto=p[1], categoria=p[2], cantidad=int(cant), bruto=bruto, neto=neto, canal=canal))

    def agrupar(*claves):
        g = defaultdict(list)
        for f in filas: g[tuple(f[k] for k in claves)].append(f)
        return sorted(g.items())
    def total(g, k): return sum(f[k] for f in g)

    mensual = [(a, m, t, c, len(g), total(g, "cantidad"), r2(total(g, "neto")), r2(total(g, "bruto") - total(g, "neto")),
                r2(total(g, "neto") / len(g))) for (a, m, c, t), g in agrupar("anyo", "mes", "categoria", "trimestre")]
    mensual = [(a, m, t, c, n, u, f, tm, d) for a, m, t, c, n, u, f, d, tm in mensual]
    segmento = []
    for (s, c), g in agrupar("segmento", "ciudad"):
        cl = len({f["cliente"] for f in g})
        segmento.append((s, c, len(g), cl, r2(total(g, "neto")), r2(total(g, "neto") / len(g)), r2(total(g, "neto") / cl)))
    prods = [(c, p, len(g), total(g, "cantidad"), r2(total(g, "neto")), r2(total(g, "neto") / len(g)))
             for (c, p), g in agrupar("categoria", "producto")]
    ranking = [(1 + sum(1 for o in prods if o[0] == c and o[4] > rev), p, c, n, u, rev, med)
               for c, p, n, u, rev, med in prods]
    ranking.sort(key=lambda r: (r[2], r[0]))
    canal = [(m, c, len(g), r2(total(g, "neto")), r2(total(g, "neto") / len(g))) for (c, m), g in agrupar("canal", "mes")]
    return {"ventas_mensual_categoria": mensual, "kpi_segmento": segmento, "ranking_productos": ranking, "ventas_canal": canal}

# tabla -> [(columna, tipo TMDL, summarizeBy)]
S, I, D = "string", "int64", "double"
TABLAS = {
 "ventas_mensual_categoria": [("anyo",I,"none"),("mes",I,"none"),("trimestre",I,"none"),("categoria",S,"none"),
    ("num_ventas",I,"sum"),("unidades",I,"sum"),("facturacion_neta",D,"sum"),("descuentos",D,"sum"),("ticket_medio",D,"average")],
 "kpi_segmento": [("segmento",S,"none"),("ciudad",S,"none"),("transacciones",I,"sum"),("clientes_activos",I,"sum"),
    ("revenue_total",D,"sum"),("pedido_medio",D,"average"),("clv_medio",D,"average")],
 "ranking_productos": [("ranking",I,"none"),("producto",S,"none"),("categoria",S,"none"),("pedidos",I,"sum"),
    ("unidades_vendidas",I,"sum"),("revenue",D,"sum"),("precio_medio",D,"average")],
 "ventas_canal": [("mes",I,"none"),("canal",S,"none"),("ventas",I,"sum"),("facturacion",D,"sum"),("ticket_medio",D,"average")],
}

def w(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w", encoding="utf-8").write(text)

def wj(path, obj): w(path, json.dumps(obj, indent=2, ensure_ascii=False) + "\n")


# ---------------- CSV y SQL ----------------
DATOS = gold()
for t, cols in TABLAS.items():
    os.makedirs(os.path.join(BASE, "datos"), exist_ok=True)
    with open(os.path.join(BASE, "datos", t + ".csv"), "w", encoding="utf-8", newline="") as f:
        out = csv.writer(f); out.writerow([c for c, _, _ in cols]); out.writerows(DATOS[t])

def sqlv(v): return "'" + v.replace("'", "''") + "'" if isinstance(v, str) else repr(v)
SQLT = {S: "STRING", I: "BIGINT", D: "DOUBLE"}
sql = ("-- Crea las 4 tablas Gold con sus datos. Ejecutar entero en el SQL Editor de Databricks.\n"
       "-- Cambia el catalogo si el tuyo se llama de otra forma (SHOW CATALOGS;).\n"
       f"USE CATALOG {CATALOGO};\nCREATE SCHEMA IF NOT EXISTS {ESQUEMA};\n")
for t, cols in TABLAS.items():
    sql += f"\nCREATE OR REPLACE TABLE {ESQUEMA}.{t} (\n  " + ",\n  ".join(f"{c} {SQLT[k]}" for c, k, _ in cols) + "\n);\n"
    sql += f"INSERT INTO {ESQUEMA}.{t} VALUES\n" + ",\n".join("  (" + ", ".join(map(sqlv, r)) + ")" for r in DATOS[t]) + ";\n"
w(os.path.join(BASE, "sql", "01_crear_tablas_gold.sql"), sql)
w(os.path.join(BASE, "sql", "02_comprobaciones.sql"),
  f"USE CATALOG {CATALOGO};\n\n-- Filas por tabla\n"
  + "\nUNION ALL ".join(f"SELECT '{t}' AS tabla, COUNT(*) AS filas FROM {ESQUEMA}.{t}" for t in TABLAS) + ";\n\n"
  f"-- Facturacion total\nSELECT ROUND(SUM(facturacion_neta), 2) AS facturacion_total FROM {ESQUEMA}.ventas_mensual_categoria;\n")

def proyecto(nombre_carpeta, local):
    carpeta = os.path.join(BASE, nombre_carpeta)
    shutil.rmtree(carpeta, ignore_errors=True)
    ROOT = carpeta
    wj(os.path.join(carpeta, "Dashboard_TechVentas.pbip"),
       {"$schema": "https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json",
        "version": "1.0", "artifacts": [{"report": {"path": "Dashboard_TechVentas.Report"}}],
        "settings": {"enableAutoRecovery": True}})

    # ---------------- Modelo semántico (TMDL) ----------------
    SM = os.path.join(ROOT, "Dashboard_TechVentas.SemanticModel")
    wj(os.path.join(SM, "definition.pbism"), {"version": "4.0", "settings": {}})
    w(os.path.join(SM, "definition", "database.tmdl"), "database\n\tcompatibilityLevel: 1567\n")
    w(os.path.join(SM, "definition", "model.tmdl"),
      "model Model\n\tculture: es-ES\n\tdefaultPowerBIDataSourceVersion: powerBI_V3\n\tsourceQueryCulture: es-ES\n\n"
      + "".join(f"ref table {t}\n" for t in TABLAS))
    if not local:
        params = [("ServerHostname", HOST), ("HttpPath", HTTP), ("Catalogo", CATALOGO)]
        w(os.path.join(SM, "definition", "expressions.tmdl"), "\n".join(
            f'expression {n} = "{v}" meta [IsParameterQuery=true, Type="Text", IsParameterQueryRequired=true]\n'
            f"\tlineageTag: {i}{i}{i}{i}{i}{i}{i}{i}-1111-4111-8111-111111111111\n" for i, (n, v) in enumerate(params, 1)))
    MT = {S: "text", I: "Int64.Type", D: "number"}
    def mv(v): return '"' + v.replace('"', '""') + '"' if isinstance(v, str) else repr(v)
    for t, cols in TABLAS.items():
        if local:
            tipos = ", ".join(f"{c} = {MT[k]}" for c, k, _ in cols)
            filas = ",\n".join("\t\t\t\t\t{" + ", ".join(map(mv, r)) + "}" for r in DATOS[t])
            m = f"let\n\t\t\t\tTabla = #table(type table [{tipos}], {{\n{filas}\n\t\t\t\t}})\n\t\t\tin\n\t\t\t\tTabla"
        else:
            m = ('let\n\t\t\t\tOrigen = DatabricksMultiCloud.Catalogs(ServerHostname, HttpPath, [Catalog = null, Database = null, EnableAutomaticProxyDiscovery = null]),\n'
                 '\t\t\t\tCat = Origen{[Name = Catalogo, Kind = "Database"]}[Data],\n'
                 f'\t\t\t\tEsq = Cat{{[Name = "{ESQUEMA}", Kind = "Schema"]}}[Data],\n'
                 f'\t\t\t\tTabla = Esq{{[Name = "{t}", Kind = "Table"]}}[Data]\n\t\t\tin\n\t\t\t\tTabla')
        body = f"table {t}\n"
        for c, tipo, agg in cols:
            body += f"\n\tcolumn {c}\n\t\tdataType: {tipo}\n\t\tsummarizeBy: {agg}\n\t\tsourceColumn: {c}\n"
        body += f"\n\tpartition {t} = m\n\t\tmode: import\n\t\tsource =\n\t\t\t{m}\n"
        w(os.path.join(SM, "definition", "tables", f"{t}.tmdl"), body)

    # ---------------- Informe (PBIR) ----------------
    RP = os.path.join(ROOT, "Dashboard_TechVentas.Report")
    wj(os.path.join(RP, "definition.pbir"), {"$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definitionProperties/2.0.0/schema.json",
       "version": "4.0", "datasetReference": {"byPath": {"path": "../Dashboard_TechVentas.SemanticModel"}}})
    D_ = os.path.join(RP, "definition")
    wj(os.path.join(D_, "version.json"), {"$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/versionMetadata/1.0.0/schema.json", "version": "2.0.0"})
    wj(os.path.join(D_, "report.json"), {"$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/report/1.0.0/schema.json",
       "themeCollection": {"baseTheme": {"name": "CY24SU10", "reportVersionAtImport": "5.61", "type": "SharedResources"}},
       "layoutOptimization": "None"})
    PAGE = "pagina_dashboard"
    wj(os.path.join(D_, "pages", "pages.json"), {"$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.0.0/schema.json",
       "pageOrder": [PAGE], "activePageName": PAGE})
    wj(os.path.join(D_, "pages", PAGE, "page.json"), {"$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/1.0.0/schema.json",
       "name": PAGE, "displayName": "Dashboard TechVentas", "displayOption": "FitToPage", "height": 720, "width": 1280})

    def col(t, c): return {"Column": {"Expression": {"SourceRef": {"Entity": t}}, "Property": c}}
    def proj(t, c, agg=None, active=False):
        if agg is None:
            f, qr = col(t, c), f"{t}.{c}"
        else:
            name = {0: "Sum", 1: "Avg"}[agg]
            f, qr = {"Aggregation": {"Expression": col(t, c), "Function": agg}}, f"{name}({t}.{c})"
        p = {"field": f, "queryRef": qr, "nativeQueryRef": c}
        if active: p["active"] = True
        return p

    visuales = []
    def vis(nombre, tipo, x, y, w_, h, roles, titulo):
        visuales.append((nombre, {"$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/visualContainer/1.0.0/schema.json",
          "name": nombre, "position": {"x": x, "y": y, "z": len(visuales) * 1000, "height": h, "width": w_, "tabOrder": len(visuales) * 1000},
          "visual": {"visualType": tipo, "query": {"queryState": {r: {"projections": p} for r, p in roles.items()}},
                     "visualContainerObjects": {"title": [{"properties": {"text": {"expr": {"Literal": {"Value": f"'{titulo}'"}}}}}]},
                     "drillFilterOtherVisuals": True}}))

    VM, KS, RK, VC = "ventas_mensual_categoria", "kpi_segmento", "ranking_productos", "ventas_canal"
    # fila 1: tarjetas + segmentadores (1280x720)
    vis("tarjeta_facturacion", "card", 13, 13, 220, 160, {"Values": [proj(VM, "facturacion_neta", 0)]}, "Facturación total")
    vis("tarjeta_transacciones", "card", 240, 13, 220, 160, {"Values": [proj(KS, "transacciones", 0)]}, "Nº transacciones")
    vis("tarjeta_ticket", "card", 467, 13, 220, 160, {"Values": [proj(VM, "ticket_medio", 1)]}, "Ticket medio")
    vis("segmentador_trimestre", "slicer", 693, 13, 280, 160, {"Values": [proj(VM, "trimestre", None, True)]}, "Trimestre")
    vis("segmentador_categoria", "slicer", 980, 13, 287, 160, {"Values": [proj(VM, "categoria", None, True)]}, "Categoría")
    # fila 2 y 3: gráficos
    vis("barras_segmento", "stackedBarChart", 13, 180, 620, 260,
        {"Category": [proj(KS, "segmento", None, True)], "Y": [proj(KS, "revenue_total", 0)], "Series": [proj(KS, "ciudad", None, True)]}, "Revenue por segmento y ciudad")
    vis("treemap_productos", "treemap", 647, 180, 620, 260,
        {"Group": [proj(RK, "categoria", None, True)], "Details": [proj(RK, "producto", None, True)], "Values": [proj(RK, "revenue", 0)]}, "Top productos")
    vis("lineas_ventas_mes", "lineChart", 13, 447, 620, 260,
        {"Category": [proj(VM, "mes", None, True)], "Y": [proj(VM, "facturacion_neta", 0)], "Series": [proj(VM, "categoria", None, True)]}, "Ventas por mes")
    vis("area_canal", "areaChart", 647, 447, 620, 260,
        {"Category": [proj(VC, "mes", None, True)], "Y": [proj(VC, "facturacion", 0)], "Series": [proj(VC, "canal", None, True)]}, "Cuota por canal")
    def lit(v): return {"expr": {"Literal": {"Value": v}}}
    for n, o in visuales:
        if o["visual"]["visualType"] == "slicer":
            o["visual"]["objects"] = {"data": [{"properties": {"mode": lit("'Basic'")}}]}
        if n == "tarjeta_transacciones":
            o["visual"]["objects"] = {"labels": [{"properties": {"labelDisplayUnits": lit("1D")}}]}
        wj(os.path.join(D_, "pages", PAGE, "visuals", n, "visual.json"), o)

proyecto("1_sin_azure", True)
proyecto("2_con_databricks", False)

tot = sum(r[6] for r in DATOS["ventas_mensual_categoria"])
def top(t, k, v):
    s = defaultdict(float)
    for r in DATOS[t]: s[r[k]] += r[v]
    return max(s, key=s.get)
print({t: len(f) for t, f in DATOS.items()})
print(f"Facturacion total {tot:,.2f} | categoria top {top('ventas_mensual_categoria', 3, 6)} | canal top {top('ventas_canal', 1, 3)}")
