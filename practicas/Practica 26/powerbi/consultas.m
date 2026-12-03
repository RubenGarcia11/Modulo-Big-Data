// Consultas Power Query (Inicio > Obtener datos > Consulta en blanco > Editor avanzado).
// Crea antes un parámetro de texto llamado RutaDatos con la carpeta de los CSV y barra final.

// ───── consulta: bajas_detalle ─────
let
    Origen = Csv.Document(File.Contents(RutaDatos & "bajas_detalle.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(Encabezados, {{"mes", type date}, {"pais", type text}, {"plan_actual", type text}, {"motivo_baja", type text}, {"canal_adquisicion", type text}, {"bajas", Int64.Type}}, "en-US")
in
    Tipos

// ───── consulta: cohortes_retencion ─────
let
    Origen = Csv.Document(File.Contents(RutaDatos & "cohortes_retencion.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(Encabezados, {{"cohorte", type date}, {"mes", type date}, {"clientes_activos", Int64.Type}, {"clientes_cohorte", Int64.Type}, {"meses_desde_alta", Int64.Type}, {"pct_retencion", type number}}, "en-US")
in
    Tipos

// ───── consulta: engagement ─────
let
    Origen = Csv.Document(File.Contents(RutaDatos & "engagement.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(Encabezados, {{"mes", type date}, {"tipo", type text}, {"genero", type text}, {"origen", type text}, {"dispositivo", type text}, {"calidad", type text}, {"sesiones", Int64.Type}, {"horas", type number}, {"espectadores", Int64.Type}, {"pct_completado", type number}}, "en-US")
in
    Tipos

// ───── consulta: kpi_mensual ─────
let
    Origen = Csv.Document(File.Contents(RutaDatos & "kpi_mensual.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(Encabezados, {{"anio_mes", type text}, {"mes", type date}, {"activos_inicio", Int64.Type}, {"activos_fin", Int64.Type}, {"altas", Int64.Type}, {"bajas", Int64.Type}, {"mrr_eur", type number}, {"clientes_pagadores", Int64.Type}, {"pct_pagos_fallidos", type number}, {"horas_vistas", type number}, {"sesiones", Int64.Type}, {"tasa_churn_pct", type number}, {"arpu_eur", type number}, {"horas_por_cliente", type number}, {"evento", type text}}, "en-US")
in
    Tipos

// ───── consulta: kpi_pais_plan ─────
let
    Origen = Csv.Document(File.Contents(RutaDatos & "kpi_pais_plan.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(Encabezados, {{"mes", type date}, {"pais", type text}, {"plan", type text}, {"mrr_eur", type number}, {"clientes_pagadores", Int64.Type}, {"pagos_fallidos", Int64.Type}, {"arpu_eur", type number}}, "en-US")
in
    Tipos

// ───── consulta: ranking_contenidos ─────
let
    Origen = Csv.Document(File.Contents(RutaDatos & "ranking_contenidos.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(Encabezados, {{"ranking_global", Int64.Type}, {"ranking_en_tipo", Int64.Type}, {"titulo", type text}, {"tipo", type text}, {"genero", type text}, {"origen", type text}, {"fecha_estreno", type date}, {"horas", type number}, {"espectadores_unicos", Int64.Type}, {"pct_completado", type number}}, "en-US")
in
    Tipos

// ───── consulta: riesgo_churn ─────
let
    Origen = Csv.Document(File.Contents(RutaDatos & "riesgo_churn.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(Encabezados, {{"cliente_id", type text}, {"fecha_corte", type date}, {"pais", type text}, {"plan_actual", type text}, {"canal_adquisicion", type text}, {"dispositivo_principal", type text}, {"antiguedad_dias", type number}, {"horas_30d", type number}, {"tendencia_consumo", type number}, {"dias_desde_ultima_sesion", type number}, {"pagos_fallidos_90d", type number}, {"tickets_90d", type number}, {"importe_medio_eur_90d", type number}, {"prob_baja", type number}, {"percentil_riesgo", type number}, {"segmento_riesgo", type text}}, "en-US")
in
    Tipos

// ───── consulta: soporte ─────
let
    Origen = Csv.Document(File.Contents(RutaDatos & "soporte.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(Encabezados, {{"mes", type date}, {"categoria", type text}, {"tickets", Int64.Type}, {"satisfaccion_media", type number}, {"horas_resolucion_media", type number}, {"pct_valorados", type number}}, "en-US")
in
    Tipos
