# realtime/processor.R
library(stringr)
library(tibble)

procesar_linea_nginx <- function(lineas_crudas) {
  # Patrón estándar de NGINX Combined
  patron <- '^([^ ]+) - ([^ ]+) \\[([^\\]]+)\\] "([^ ]+) ([^ ]+) ([^"]+)" (\\d{3}) (\\d+) "[^"]*" "([^"]*)"'
  
  coincidencias <- str_match(lineas_crudas, patron)
  validos <- !is.na(coincidencias[, 1])
  
  if (sum(validos) == 0) return(NULL)
  
  # Extraer y estructurar en caliente
  df <- tibble(
    IP = coincidencias[validos, 2],
    Identidad = "-",
    Usuario = coincidencias[validos, 3],
    Fecha = str_extract(coincidencias[validos, 4], "^[^:]+"),
    Hora = str_extract(coincidencias[validos, 4], "(?<=:)\\d{2}:\\d{2}:\\d{2}"),
    Metodo = coincidencias[validos, 5],
    Ruta = coincidencias[validos, 6],
    Protocolo = coincidencias[validos, 7],
    Codigo_HTTP = coincidencias[validos, 8],
    Tamanio = as.numeric(coincidencias[validos, 9]),
    Origen = "-",
    User_Agent = coincidencias[validos, 10],
    Espacio_Especial = "-"
  )
  return(df)
}
