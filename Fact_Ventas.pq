let
    Origen = Excel.Workbook(File.Contents("C:\RUTA\Pipeline_ETL_Dataset.xlsx"), null, true),
    Hoja_ventas = Origen{[Item = "ventas", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja_ventas, [PromoteAllScalars = true]),

    // Tipado ANTES del merge: fecha_venta como Date es lo que permite armar la linea de tiempo (Modulo 7).
    TiposCorregidos = Table.TransformColumnTypes(
        EncabezadosPromovidos,
        {{"id_venta", Int64.Type}, {"fecha_venta", type date}, {"id_cliente", Int64.Type},
         {"id_producto", Int64.Type}, {"cantidad", Int64.Type}, {"precio_unitario", type number},
         {"descuento", type number}, {"total_venta", type number}, {"canal", type text}},
        "es-AR"),

    // Left outer: se conservan las 50 ventas aunque algun id_producto no exista en Dim_Productos.
    // Un inner join descartaria ventas en silencio y los ingresos quedarian subestimados.
    // Es seguro porque Dim_Productos ya no tiene id_producto duplicados (no se multiplican filas).
    MergeProductos = Table.NestedJoin(
        TiposCorregidos, {"id_producto"}, Dim_Productos, {"id_producto"},
        "Dim_Productos", JoinKind.LeftOuter),

    // Se expanden solo nombre_producto y categoria: el resto de atributos ya vive en la dimension y
    // traerlos duplicaria datos en la tabla de hechos.
    ProductoExpandido = Table.ExpandTableColumn(
        MergeProductos, "Dim_Productos", {"nombre_producto", "categoria"})
in
    ProductoExpandido
