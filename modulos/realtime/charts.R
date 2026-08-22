# realtime/charts.R
library(ggplot2)
library(plotly)
library(dplyr)
library(scales)

# 1. Peticiones por segundo / tiempo
plot_peticiones_tiempo <- function(df) {
  req(df, nrow(df) > 0)
  df_g <- df %>% count(Hora) %>% tail(30) # Últimos 30 lapsos
  p <- ggplot(df_g, aes(x = Hora, y = n, group = 1)) +
    geom_line(color = "#00c0ef", size = 1) +
    geom_point(color = "#0073b7", size = 2) +
    labs(title = "Monitoreo de Carga: Peticiones por Segundo", x = "Tiempo Real", y = "Peticiones") +
    theme_minimal() + theme(axis.text.x = element_text(angle = 45, hjust = 1))
  ggplotly(p)
}

# 2. Códigos de Estado Activos (CORREGIDO)
plot_errores_activos <- function(df) {
  req(df, nrow(df) > 0)
  df$Codigo_HTTP <- as.character(df$Codigo_HTTP)
  df_g <- df %>% count(Codigo_HTTP)
  
  p <- ggplot(df_g, aes(x = Codigo_HTTP, y = n, fill = Codigo_HTTP)) +
    geom_col(width = 0.5) +
    labs(title = "Estado del Servidor (Códigos HTTP)", x = "Código", y = "Frecuencia") +
    theme_minimal()
  ggplotly(p)
}

# 3. Top IPs
plot_top_ips_realtime <- function(df) {
  req(df, nrow(df) > 0)
  df_g <- df %>% count(IP) %>% top_n(5, n)
  p <- ggplot(df_g, aes(x = reorder(IP, n), y = n)) +
    geom_col(fill = "#605ca8", width = 0.6) +
    coord_flip() +
    labs(title = "Top 5 IPs Más Activas", x = "Dirección IP", y = "Peticiones") +
    theme_minimal()
  ggplotly(p)
}

# 4. Ancho de banda consumido
plot_ancho_banda <- function(df) {
  req(df, nrow(df) > 0)
  df_g <- df %>% group_by(Hora) %>% summarise(Bytes = sum(Tamanio, na.rm = TRUE)) %>% tail(20)
  p <- ggplot(df_g, aes(x = Hora, y = Bytes, group = 1)) +
    geom_area(fill = "#00a65a", alpha = 0.4, color = "#00a65a") +
    scale_y_continuous(labels = label_comma()) +
    labs(title = "Ancho de Banda Transmitido (Bytes/Seg)", x = "Hora", y = "Bytes") +
    theme_minimal() + theme(axis.text.x = element_text(angle = 45, hjust = 1))
  ggplotly(p)
}

# 5. Recursos más pedidos
plot_recursos_activos <- function(df) {
  req(df, nrow(df) > 0)
  df_g <- df %>% count(Ruta) %>% top_n(5, n)
  p <- ggplot(df_g, aes(x = reorder(Ruta, n), y = n)) +
    geom_col(fill = "#ff851b", width = 0.5) +
    coord_flip() +
    labs(title = "Rutas/Recursos Bajo Mayor Demanda", x = "Recurso", y = "Peticiones") +
    theme_minimal()
  ggplotly(p)
}
