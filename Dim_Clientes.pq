let
    Origen = Excel.Workbook(File.Contents("C:\RUTA\Pipeline_ETL_Dataset.xlsx"), null, true),
    Hoja_clientes = Origen{[Item = "clientes", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja_clientes, [PromoteAllScalars = true]),

    // Se eliminan duplicados SOLO por id_cliente (no por todas las columnas): el sistema origen
    // reintenta el alta y repite el registro. Dim_Clientes necesita PK unica para que la relacion
    // 1:N con Fact_Ventas (Modulo 8) funcione; deduplicar por todas las columnas dejaria pasar
    // un mismo id con algun campo distinto.
    SinDuplicadosPorId = Table.Distinct(EncabezadosPromovidos, {"id_cliente"}),

    // Los nulos de email (id 9) y ciudad (id 11) se reemplazan por "Sin datos" y NO se eliminan las filas:
    // son clientes reales que pueden tener ventas; borrarlos dejaria ventas huerfanas y
    // subestimaria los analisis por cliente. Ninguno de los dos campos participa de calculos.
    NulosReemplazados = Table.ReplaceValue(
        SinDuplicadosPorId, null, "Sin datos", Replacer.ReplaceValue, {"email", "ciudad"}),

    // Se tipa al final, con cultura es-AR, para que fecha_registro no invierta dia y mes.
    TiposCorregidos = Table.TransformColumnTypes(
        NulosReemplazados,
        {{"id_cliente", Int64.Type}, {"nombre_cliente", type text}, {"email", type text},
         {"ciudad", type text}, {"pais", type text}, {"segmento", type text},
         {"fecha_registro", type date}},
        "es-AR")
in
    TiposCorregidos
