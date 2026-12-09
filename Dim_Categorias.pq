let
    Origen = Excel.Workbook(File.Contents("C:\RUTA\Pipeline_ETL_Dataset.xlsx"), null, true),
    Hoja_categorias = Origen{[Item = "categorias", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja_categorias, [PromoteAllScalars = true]),

    // Tabla de referencia sin problemas de calidad: solo requiere tipado correcto.
    TiposCorregidos = Table.TransformColumnTypes(
        EncabezadosPromovidos,
        {{"id_categoria", Int64.Type}, {"nombre_categoria", type text}, {"descripcion", type text}})
in
    TiposCorregidos
