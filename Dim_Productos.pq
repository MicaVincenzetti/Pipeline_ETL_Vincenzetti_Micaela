let
    Origen = Excel.Workbook(File.Contents("C:\RUTA\Pipeline_ETL_Dataset.xlsx"), null, true),
    Hoja_productos = Origen{[Item = "productos", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja_productos, [PromoteAllScalars = true]),

    // Duplicado por id_producto (el 103, Monitor 4K, aparece dos veces). Con la PK repetida el Merge
    // con Fact_Ventas multiplicaria filas de ventas e inflaria los ingresos.
    SinDuplicadosPorId = Table.Distinct(EncabezadosPromovidos, {"id_producto"}),

    // Para tomar el precio real del producto se lee la hoja ventas directo del Excel (no la consulta
    // Fact_Ventas, que depende de esta y generaria una referencia circular).
    VentasHoja = Table.PromoteHeaders(Origen{[Item = "ventas", Kind = "Sheet"]}[Data], [PromoteAllScalars = true]),

    // El precio nulo (SSD Externo 1TB) es critico: sin precio no hay ingreso. No se elimina la fila
    // (dejaria 11 productos y ventas sin producto) ni se pone 0 (distorsiona promedios). Se reemplaza por
    // el precio_unitario promedio al que ese producto ya se vendio, que es un dato real del propio sistema
    // y mas fiable que una mediana general de precios.
    PrecioImputado = Table.FromRecords(Table.TransformRows(
        SinDuplicadosPorId,
        (fila) => Record.TransformFields(fila, {{"precio", (p) =>
            if p = null
            then List.Average(Table.SelectRows(VentasHoja, (v) => v[id_producto] = fila[id_producto])[precio_unitario])
            else p}}))),

    // La categoria nula (Laptop Gaming Pro) se completa con la categoria de otro producto de su misma
    // subcategoria (Laptops = Computacion). Hay evidencia en los datos; si no existiera, queda "Sin Categoria"
    // para no inventar una asignacion.
    CategoriaCompletada = Table.FromRecords(Table.TransformRows(
        PrecioImputado,
        (fila) => Record.TransformFields(fila, {{"categoria", (c) =>
            if c = null
            then (try Table.SelectRows(PrecioImputado, (r) => r[subcategoria] = fila[subcategoria] and r[categoria] <> null){0}[categoria]
                  otherwise "Sin Categoría")
            else c}}))),

    TiposCorregidos = Table.TransformColumnTypes(
        CategoriaCompletada,
        {{"id_producto", Int64.Type}, {"nombre_producto", type text}, {"categoria", type text},
         {"subcategoria", type text}, {"precio", type number}, {"costo", type number},
         {"stock", Int64.Type}, {"activo", Int64.Type}},
        "es-AR")
in
    TiposCorregidos
