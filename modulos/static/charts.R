# modulos/static/charts.R
library(tidyverse)
library(plotly)

generar_analisis_reactivo <- function(df, columnas_seleccionadas){
  
  if(nrow(df) == 0 || is.null(columnas_seleccionadas) || length(columnas_seleccionadas) == 0){
    return(plot_ly() %>% layout(title = list(text = "Esperando selección de columnas...", color = "white"),
                                paper_bgcolor = '#262626', plot_bgcolor = '#262626'))
  }
  
  cols <- columnas_seleccionadas
  
  # Configuración base del tema oscuro para Plotly
  tema_oscuro <- function(p, titulo, x_lab = "", y_lab = "") {
    p %>% layout(
      title = list(text = titulo, font = list(color = '#ffffff', size = 16)),
      xaxis = list(title = x_lab, gridcolor = '#333333', tickfont = list(color = '#cccccc'), titlefont = list(color = '#ffffff')),
      yaxis = list(title = y_lab, gridcolor = '#333333', tickfont = list(color = '#cccccc'), titlefont = list(color = '#ffffff')),
      paper_bgcolor = '#262626',
      plot_bgcolor = '#262626',
      legend = list(font = list(color = '#ffffff')),
      margin = list(l = 50, r = 30, t = 60, b = 50)
    ) %>% 
    config(displayModeBar = FALSE) # DESACTIVA los botones molestos de mover/editar sobre el gráfico
  }

  # PRIORIDAD 1: Análisis de Seguridad y Errores Críticos (Ruta + Código HTTP)
  if(all(c("Ruta", "Codigo_HTTP") %in% cols)){
    df_errores <- df %>%
      mutate(Codigo_HTTP = suppressWarnings(as.numeric(Codigo_HTTP))) %>%
      filter(!is.na(Codigo_HTTP), Codigo_HTTP >= 400) %>%
      count(Ruta, Codigo_HTTP, sort = TRUE) %>% head(15)
    
    if(nrow(df_errores) > 0){
      p <- plot_ly(df_errores, x = ~n, y = ~reorder(Ruta, n), type = 'bar', 
                   color = ~factor(Codigo_HTTP), colors = 'Reds', orientation = 'h')
      return(tema_oscuro(p, "Auditoría de Seguridad: TOP Recursos con Errores (>=400)", "Peticiones Fallidas", ""))
    }
  }
  
  # PRIORIDAD 2: Análisis de Respuestas del Servidor (Solo Código HTTP)
  if("Codigo_HTTP" %in% cols){
    df_status <- df %>% count(Codigo_HTTP, sort = TRUE)
    p <- plot_ly(df_status, labels = ~Codigo_HTTP, values = ~n, type = 'pie',
                 textinfo = 'label+percent', marker = list(colors = c('#2ec4b6', '#e71d36', '#ff9f1c', '#011627')))
    return(p %>% layout(title = list(text = "Métrica Operacional: Distribución de Estados HTTP", font = list(color = '#ffffff')),
                        paper_bgcolor = '#262626', plot_bgcolor = '#262626', legend = list(font = list(color = '#ffffff'))) %>% config(displayModeBar = FALSE))
  }
  
  # PRIORIDAD 3: Análisis de Auditoría de Accesos (Solo IPs)
  if("IP" %in% cols){
    df_ips <- df %>% count(IP, sort = TRUE) %>% head(10)
    p <- plot_ly(df_ips, x = ~n, y = ~reorder(IP, n), type = 'bar', orientation = 'h',
                 marker = list(color = '#2ec4b6'))
    return(tema_oscuro(p, "Control de Accesos: TOP 10 Direcciones IP Más Activas", "Número de Peticiones", ""))
  }
  
  # PRIORIDAD 4: Gestión de Tráfico Temporal (Solo Hora)
  if("Hora" %in% cols){
    df_horas <- df %>% mutate(Hora_Bloque = str_extract(Hora, "^\\d{2}")) %>% count(Hora_Bloque)
    p <- plot_ly(df_horas, x = ~Hora_Bloque, y = ~n, type = 'scatter', mode = 'lines+markers',
                 line = list(color = '#2ec4b6', width = 3), marker = list(size = 8))
    return(tema_oscuro(p, "Demanda del Sistema: Curva de Carga de Tráfico por Hora", "Hora del Día", "Peticiones Totales"))
  }
  
  # PRIORIDAD 5: Caso "Todos los Campos" o combinaciones generales (User-Agent o Métodos)
  if("User_Agent" %in% cols){
    df_ua <- df %>% count(User_Agent, sort = TRUE) %>% head(5)
    p <- plot_ly(df_ua, x = ~n, y = ~reorder(str_trunc(User_Agent, 40), n), type = 'bar', orientation = 'h', marker = list(color = '#ff9f1c'))
    return(tema_oscuro(p, "Auditoría Tecnológica: Navegadores / Clientes Más Comunes", "Frecuencia", ""))
  }
  
  if("Metodo" %in% cols){
    df_metodos <- df %>% count(Metodo, sort = TRUE)
    p <- plot_ly(df_metodos, x = ~Metodo, y = ~n, type = 'bar', marker = list(color = '#2ec4b6'))
    return(tema_oscuro(p, "Análisis de Operaciones: Tipos de Métodos HTTP Detectados", "", "Cantidad"))
  }
  
  # CONTROL POR DEFECTO: Si selecciona cosas que no hacen métricas lógicas (como Fecha o Identidad solas)
  p <- plot_ly()
  return(tema_oscuro(p, "Selecciona campos como IP, Ruta, Hora o Código HTTP para ver gráficas predictivas"))
}
