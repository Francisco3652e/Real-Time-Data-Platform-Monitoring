library(data.table)

source("modulos/realtime/processor.R")

escuchar_logs <- function() {

  ruta_log <- "/var/log/nginx/ecocanje_access.log"

  ruta_buffer <- "logs_realtime_acumulados.csv"

  if(!file.exists(ruta_log)){

    stop("No existe access.log")

  }

  con <- file(ruta_log, open = "r")

  seek(con, where = file.info(ruta_log)$size)

  repeat {

    lineas <- readLines(
      con,
      n = 100,
      warn = FALSE
    )

    if(length(lineas) > 0){

      df <- procesar_linea_nginx(lineas)

      if(!is.null(df)){

        fwrite(
          df,
          ruta_buffer,
          append = TRUE
        )

      }

    }

    Sys.sleep(1)

  }

}
