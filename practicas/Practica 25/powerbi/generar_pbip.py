#!/usr/bin/env python3
"""Genera el proyecto Power BI (PBIP) Dashboard_TechVentas: modelo semántico (TMDL)
conectado a Azure Databricks + informe (PBIR) con los visuales de la práctica."""
import json, os, shutil

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Dashboard_TechVentas")
CATALOGO, ESQUEMA = "databricks_techventas_pbi", "gold"
HOST = "adb-XXXXXXXXXXXXXXXX.XX.azuredatabricks.net"   # <- cambiar en Power BI Desktop (parámetros)
HTTP = "/sql/1.0/warehouses/XXXXXXXXXXXXXXXX"          # <- cambiar en Power BI Desktop (parámetros)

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

shutil.rmtree(ROOT, ignore_errors=True)
w(os.path.join(os.path.dirname(ROOT), "Dashboard_TechVentas.pbip"), "")
wj(os.path.join(os.path.dirname(ROOT), "Dashboard_TechVentas.pbip"),
   {"$schema": "https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json",
    "version": "1.0", "artifacts": [{"report": {"path": "Dashboard_TechVentas/Dashboard_TechVentas.Report"}}],
    "settings": {"enableAutoRecovery": True}})

# ---------------- Modelo semántico (TMDL) ----------------
SM = os.path.join(ROOT, "Dashboard_TechVentas.SemanticModel")
wj(os.path.join(SM, "definition.pbism"), {"version": "4.0", "settings": {}})
w(os.path.join(SM, "definition", "database.tmdl"), "database\n\tcompatibilityLevel: 1567\n")
w(os.path.join(SM, "definition", "model.tmdl"),
  "model Model\n\tculture: es-ES\n\tdefaultPowerBIDataSourceVersion: powerBI_V3\n\tsourceQueryCulture: es-ES\n\n"
  + "".join(f"ref table {t}\n" for t in TABLAS)
  + "\nref expression ServerHostname\nref expression HttpPath\n")
w(os.path.join(SM, "definition", "expressions.tmdl"),
  f'expression ServerHostname = "{HOST}" meta [IsParameterQuery=true, Type="Text", IsParameterQueryRequired=true]\n'
  "\tlineageTag: 11111111-1111-4111-8111-111111111111\n\n"
  f'expression HttpPath = "{HTTP}" meta [IsParameterQuery=true, Type="Text", IsParameterQueryRequired=true]\n'
  "\tlineageTag: 22222222-2222-4222-8222-222222222222\n")
for t, cols in TABLAS.items():
    m = (f'let\n\t\t\t\tOrigen = DatabricksMultiCloud.Catalogs(ServerHostname, HttpPath, [Catalog = null, Database = null, EnableAutomaticProxyDiscovery = null]),\n'
         f'\t\t\t\tCat = Origen{{[Name = "{CATALOGO}", Kind = "Database"]}}[Data],\n'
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
for n, o in visuales:
    wj(os.path.join(D_, "pages", PAGE, "visuals", n, "visual.json"), o)
print("Proyecto generado en", ROOT)
