# modulos/static/preview.R
library(DT)
library(dplyr)

renderizar_tabla_preview <- function(df_muestra, columnas_visibles) {
  req(df_muestra)
  req(columnas_visibles)
  
  datos_filtrados <- df_muestra %>% select(any_of(columnas_visibles))
  
  datatable(
    datos_filtrados,
    options = list(
      pageLength = 7,
      scrollX = TRUE,
      autoWidth = TRUE,
      columnDefs = list(list(className = 'dt-center', targets = '_all'))
    )
  )
}
