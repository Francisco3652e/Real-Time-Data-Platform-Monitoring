# modulos/static/parser_logs.R
library(tidyverse)
library(data.table)
library(stringr)

parse_log_file_completo <- function(ruta_archivo, tipo_log = "apache") {
  
  # Expresiones regulares ultra-estrictas y seguras
  patron <- if (tipo_log == "nginx") {
    '^([^ ]+) - ([^ ]+) \\[([^\\]]+)\\] "([^ ]+) ([^ ]+) ([^"]+)" (\\d{3}) (\\d+) "[^"]*" "([^"]*)"'
  } else {
    '^([^ ]+) ([^ ]+) ([^ ]+) \\[([^:]+):(\\d{2}:\\d{2}:\\d{2}) [^\\]]+\\] "([^ ]+) ([^ ]+) [^"]+" (\\d{3}) ([^ ]+) "([^"]*)" "([^"]*)"'
  }
  
  archivo_salida_completo <- tempfile(fileext = "_completo.csv")
  tamanio_bloque <- 50000
  primera_iteracion <- TRUE
  coincidencias_encontradas <- FALSE
  
  con <- file(ruta_archivo, "r")
  on.exit(close(con))
  
  while (TRUE) {
    lineas <- readLines(con, n = tamanio_bloque, warn = FALSE)
    if (length(lineas) == 0) break
    
    coincidencias <- str_match(lineas, patron)
    validos <- !is.na(coincidencias[, 1])
    
    if (sum(validos) > 0) {
      coincidencias_encontradas <- TRUE
      cols_disponibles <- ncol(coincidencias)
      
      if (tipo_log == "nginx") {
        # Validar dimensionalidad antes de acceder a índices para blindar el hilo
        if (cols_disponibles < 10) next
        
        df_bloque <- tibble(
          IP = coincidencias[validos, 2],
          Identidad = "-",
          Usuario = coincidencias[validos, 3],
          Fecha = str_extract(coincidencias[validos, 4], "^[^:]+"),
          Hora = str_extract(coincidencias[validos, 4], "(?<=:)\\d{2}:\\d{2}:\\d{2}"),
          Metodo = coincidencias[validos, 5],
          Ruta = coincidencias[validos, 6],
          Protocolo = coincidencias[validos, 7],
          Codigo_HTTP = coincidencias[validos, 8],
          Tamanio = coincidencias[validos, 9],
          Origen = "-",
          User_Agent = coincidencias[validos, 10],
          Espacio_Especial = "-"
        )
      } else {
        if (cols_disponibles < 13) next
        
        df_bloque <- tibble(
          IP = coincidencias[validos, 2],
          Identidad = coincidencias[validos, 3],
          Usuario = coincidencias[validos, 4],
          Fecha = coincidencias[validos, 5],
          Hora = coincidencias[validos, 6],
          Metodo = coincidencias[validos, 7],
          Ruta = coincidencias[validos, 8],
          Protocolo = coincidencias[validos, 9],
          Codigo_HTTP = coincidencias[validos, 10],
          Tamanio = as.numeric(gsub("[^0-9]", "", coincidencias[validos, 11])),
          Origen = coincidencias[validos, 12],
          User_Agent = coincidencias[validos, 13],
          Espacio_Especial = "-"
        )
      }
      
      fwrite(df_bloque, file = archivo_salida_completo, append = !primera_iteracion, row.names = FALSE)
      primera_iteracion <- FALSE
    }
    if (length(lineas) < tamanio_bloque) break
  }
  
  if (!coincidencias_encontradas) {
    stop("El archivo no contiene el formato estructurado del servidor web seleccionado.")
  }
  
  return(archivo_salida_completo)
}
