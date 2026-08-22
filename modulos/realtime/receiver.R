obtener_ruta_buffer <- function() {
  # Si está corriendo dentro de Kubernetes, usa el montaje. Si no, la ruta local.
  if (dir.exists("/app/shared")) {
    return("/app/shared/logs_realtime_acumulados.csv")
  } else {
    return("/home/fran/r-log-processor/shared/logs_realtime_acumulados.csv")
  }
}

inicializar_buffer <- function() {

  ruta <- obtener_ruta_buffer()

  if(!file.exists(ruta)){

    writeLines(
      "IP,Identidad,Usuario,Fecha,Hora,Metodo,Ruta,Protocolo,Codigo_HTTP,Tamanio,Origen,User_Agent,Espacio_Especial",
      ruta
    )

  }

}
