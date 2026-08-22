# modulos/static/cleaning.R
library(data.table)
library(stringr)

limpiar_datos_estaticos <- function(ruta_csv_temporal) {
  df <- fread(ruta_csv_temporal)
  
  if (nrow(df) == 0) return(df)
  
  # Separar Fecha y Hora del formato [11/Jun/2026:17:18:50 +0000]
  df[, Fecha := str_extract(Fecha_Hora, "^[^:]+")]
  df[, Hora := str_extract(Fecha_Hora, "(?<=:)\\d{2}:\\d{2}:\\d{2}")]
  
  # Limpiar tamaños vacíos o guiones "-" cambiándolos por 0 numérico
  df[, Tamanio := as.numeric(ifelse(Tamanio == "-", 0, Tamanio))]
  
  # Asegurar caracteres de códigos HTTP
  df[, Codigo_HTTP := as.character(Codigo_HTTP)]
  
  # Eliminar columna temporal de origen
  df[, Fecha_Hora := NULL]
  
  # Sobrescribir el CSV con los datos limpios optimizados
  fwrite(df, ruta_csv_temporal)
  return(ruta_csv_temporal)
}
