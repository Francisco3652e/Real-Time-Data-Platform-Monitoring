library(data.table)

source("modulos/realtime/processor.R")
source("modulos/realtime/receiver.R")

ruta_log <- "/var/log/nginx/ecocanje_access.log"
ruta_buffer <- obtener_ruta_buffer()

cat("=== COLLECTOR NGINX INICIADO ===\n")
cat("Leyendo:", ruta_log, "\n")
cat("Escribiendo:", ruta_buffer, "\n")

if (!file.exists(ruta_log)) {
  stop(paste("No existe:", ruta_log))
}

inicializar_buffer()

con <- file(ruta_log, "r")

seek(con, where = file.info(ruta_log)$size)

repeat {

  lineas <- readLines(con, n = 50, warn = FALSE)

  if(length(lineas) > 0){

    df <- procesar_linea_nginx(lineas)

    if(!is.null(df) && nrow(df) > 0){

      fwrite(
        df,
        ruta_buffer,
        append = TRUE,
        col.names = FALSE
      )

      cat(
        format(Sys.time(), "%H:%M:%S"),
        "- Procesadas:",
        nrow(df),
        "lineas\n"
      )
    }
  }

  Sys.sleep(1)
}
