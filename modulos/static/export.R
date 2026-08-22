# modulos/static/export.R
library(data.table)
library(jsonlite)

ejecutar_descarga_csv <- function(ruta_csv_completo, destino_archivo) {
  file.copy(ruta_csv_completo, destino_archivo)
}

ejecutar_descarga_json <- function(ruta_csv_completo, destino_archivo) {
  datos_totales <- fread(ruta_csv_completo)
  write_json(datos_totales, destino_archivo, pretty = TRUE)
}
