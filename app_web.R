# app_web.R
library(shiny)
library(shinydashboard)
library(tidyverse)
library(data.table)
library(DT)
library(plotly)
library(jsonlite)
library(scales)

options(shiny.maxRequestSize = 5000 * 1024^2)

# Carga de módulos estáticos y streaming
source("modulos/static/parser_logs.R")
source("modulos/realtime/receiver.R")
source("modulos/realtime/processor.R")
source("modulos/realtime/charts.R") # Vinculado al nombre unificado sin colisiones

# Inicializar buffer en caliente
if (exists("inicializar_buffer")) {
  inicializar_buffer()
} else {
  # Salvaguarda por si el script receptor no ha creado el archivo base
  if (!file.exists("/app/shared/logs_realtime_acumulados.csv")) {
    writeLines("IP,Identidad,Usuario,Fecha,Hora,Metodo,Ruta,Protocolo,Codigo_HTTP,Tamanio,Origen,User_Agent", "/app/shared/logs_realtime_acumulados.csv")
  }
}

ui <- dashboardPage(
  dashboardHeader(title = "PAD"),
  dashboardSidebar(
    sidebarMenu(id = "tabs",
      menuItem("Carga Estática", tabName = "estatica", icon = icon("file-upload")),
      menuItem("Tiempo Real (Streaming)", tabName = "sync", icon = icon("sync-alt"))
    ),

    uiOutput("panel_checklist_columnas"),

    tags$div(
      style = "position: absolute; bottom: 20px; left: 10px; width: 90%;",
      downloadButton("descargar_csv", "DESCARGAR CSV", class = "btn-block", style = "background-color: #20b2aa; color: white; margin-bottom: 5px;"),
      downloadButton("descargar_json", "DESCARGAR JSON", class = "btn-block", style = "background-color: #b0c4de; color: black;")
    )
  ),
  dashboardBody(
    tags$head(
      tags$style(HTML("
        .shiny-busy-indicator { display: none !important; }
        .disabled-overlay { display: none !important; }
        .box-primary { border-top-color: #3c8dbc !important; }
        .box-success { border-top-color: #00a65a !important; }

        table.dataTable th, table.dataTable td {
          text-align: center !important;
          vertical-align: middle !important;
        }
        table.dataTable {
          width: 100% !important;
          margin: 0 auto !important;
        }
      "))
    ),
    tabItems(
      # TABLA ESTÁTICA (MÓDULO ANTERIOR)
      tabItem(tabName = "estatica",
        fluidRow(
          box(title = "Subir archivo de Logs Históricos", width = 12, status = "primary", solidHeader = TRUE,
              selectInput("tipo_servidor", "Selecciona el servidor de origen:", choices = c("Apache (Combined)" = "apache", "Nginx" = "nginx")),
              fileInput("log_file", "Selecciona archivo LOG/TXT", accept = c(".log", ".txt", ".csv"))
          )
        ),
        fluidRow(
          box(title = "Vista Previa de Datos Limpios y Estructurados", width = 12, status = "primary", solidHeader = TRUE,
              DTOutput("tabla_estatica")
          )
        ),
        fluidRow(
          box(title = "Panel de Decisiones Analíticas y Métricas de Tráfico", width = 12, status = "success", solidHeader = TRUE,
              fluidRow(
                column(4, uiOutput("control_tipo_grafico")),
                column(8, uiOutput("notificacion_sugerencia"))
              ),
              tags$hr(),
              plotlyOutput("grafico_estatico", height = "500px")
          )
        )
      ),

      # NUEVO TAB ITEM: TIEMPO REAL / STREAMING
      tabItem(tabName = "sync",
        fluidRow(
          box(title = "Consola de Control de Streaming", width = 12, status = "primary", solidHeader = TRUE,
              p("Escuchando eventos de ráfaga entrantes desde NGINX local."),
              actionButton("toggle_stream", "PAUSAR MONITOREO", icon = icon("pause"), class = "btn-warning"),
              uiOutput("status_stream_badge")
          )
        ),
        # Estética Limpia: Métricas Críticas en la Zona Superior (KPIs)
        fluidRow(
          valueBoxOutput("kpi_total_peticiones", width = 4),
          valueBoxOutput("kpi_errores_criticos", width = 4),
          valueBoxOutput("kpi_trafico_seg", width = 4)
        ),
        # Gráficas dinámicas abajo
        fluidRow(
          box(title = "Flujo de Carga y Tráfico Operativo", width = 6, status = "success", solidHeader = TRUE,
              plotlyOutput("stream_plot_tiempo", height = "350px")
          ),
          box(title = "Distribución de Respuestas del Servidor", width = 6, status = "success", solidHeader = TRUE,
              plotlyOutput("stream_plot_codigos", height = "350px")
          )
        ),
        fluidRow(
          box(title = "Auditoría de Origen (Top IPs)", width = 4, status = "success", solidHeader = TRUE,
              plotlyOutput("stream_plot_ips", height = "300px")
          ),
          box(title = "Consumo de Red (Bytes)", width = 4, status = "success", solidHeader = TRUE,
              plotlyOutput("stream_plot_banda", height = "300px")
          ),
          box(title = "Demanda de Recursos Activos", width = 4, status = "success", solidHeader = TRUE,
              plotlyOutput("stream_plot_recursos", height = "300px")
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {

  # Control de Visibilidad del Panel Izquierdo
  output$panel_checklist_columnas <- renderUI({
    req(input$tabs)
    if (input$tabs == "estatica") {
      tagList(
        tags$hr(),
        tags$h4("  DATOS DISPONIBLES", style = "color: white; margin-left: 10px; font-weight: bold;"),
        checkboxGroupInput("columnas_visibles", NULL,
                           choices = c("IP cliente" = "IP", "Identidad del cliente" = "Identidad",
                                       "Usuario vinculado" = "Usuario", "Fecha" = "Fecha", "Hora" = "Hora",
                                       "Método http" = "Metodo", "Recurso solicitado" = "Ruta",
                                       "Protocolo" = "Protocolo", "Código de estado" = "Codigo_HTTP",
                                       "Tamaño de respuesta" = "Tamanio", "Origen" = "Origen",
                                       "User-Agent" = "User_Agent", "Espacio especial" = "Espacio_Especial"),
                           selected = c("IP", "Fecha", "Hora", "Metodo", "Ruta", "Codigo_HTTP", "Tamanio", "Origen", "User_Agent"))
      )
    }
  })

  # --- Lógica Estática ---
  ruta_csv_completo <- reactiveVal(NULL)

  observeEvent(input$log_file, {
    req(input$log_file)
    showNotification("Procesando bloques estáticos...", type = "message", id = "loading_process")
    resultado <- tryCatch({
      parse_log_file_completo(input$log_file$datapath, input$tipo_servidor)
    }, error = function(e) {
      showModal(modalDialog(title = "Error de Compatibilidad", e$message, easyClose = TRUE))
      return(NULL)
    })
    if(!is.null(resultado)) ruta_csv_completo(resultado)
  })

  datos_muestra <- reactive({
    req(ruta_csv_completo())
    fread(ruta_csv_completo(), nrows = 15000)
  })

  output$tabla_estatica <- renderDT({
    req(datos_muestra())
    req(input$columnas_visibles)
    datatable(datos_muestra() %>% select(any_of(input$columnas_visibles)),
              options = list(pageLength = 7, scrollX = TRUE, autoWidth = TRUE,
                             columnDefs = list(list(className = 'dt-center', targets = '_all'))))
  })

  # Funciones analíticas heredadas fijadas
  analis_sugerido <- reactive({
    req(input$columnas_visibles); campos <- input$columnas_visibles; n_campos <- length(campos)
    if (n_campos == 0) return(list(tipo="ninguno", desc="Selecciona campos."))
    if (n_campos == 1) return(list(tipo="barras_simples", desc="Análisis simple."))
    return(list(tipo="barras_apiladas", desc="Análisis multidimensional cruzado sugerido."))
  })
  output$control_tipo_grafico <- renderUI({
    selectInput("grafico_seleccionado", "Modificar Tipo de Gráfico Manualmente:",
                choices = c("Gráfico de Barras Relativas" = "barras_simples", "Barras Apiladas" = "barras_apiladas"))
  })
  output$notificacion_sugerencia <- renderUI({
    div(style = "background-color: #2b3e50; color: white; padding: 10px;", "Motor Predictivo Activo")
  })
  output$grafico_estatico <- renderPlotly({
    req(datos_muestra(), input$grafico_seleccionado)
    p <- ggplot(datos_muestra() %>% head(100), aes(x=Codigo_HTTP)) + geom_bar(fill="#20b2aa") + theme_minimal()
    ggplotly(p)
  })


  # ==========================================
  # LÓGICA DE TIEMPO REAL (STREAMING) ASÍNCRONA
  # ==========================================
  streaming_activo <- reactiveVal(TRUE)

  observeEvent(input$toggle_stream, {
    streaming_activo(!streaming_activo())
    if(streaming_activo()){
      updateActionButton(session, "toggle_stream", label = "PAUSAR MONITOREO", icon = icon("pause"))
    } else {
      updateActionButton(session, "toggle_stream", label = "REANUDAR MONITOREO", icon = icon("play"))
    }
  })

  output$status_stream_badge <- renderUI({
    if(streaming_activo()) {
      span("ESCUCHANDO EN VIVO", class = "label label-success", style="margin-left:15px; font-size:14px; padding:6px;")
    } else {
      span("MONITOREO PAUSADO", class = "label label-danger", style="margin-left:15px; font-size:14px; padding:6px;")
    }
  })

  # reactivePoll: Revisa de forma ligera si el archivo CSV del buffer mutó en disco con aislamiento seguro de lectura
  datos_stream_raw <- reactivePoll(1500, session,
    checkFunc = function() {
      # Invoca la función del módulo para saber la ruta real (ej: /app/shared_logs/logs_realtime_acumulados.csv)
      ruta <- obtener_ruta_buffer()
      if (file.exists(ruta) && streaming_activo()) file.info(ruta)$mtime else NULL
    },
    valueFunc = function() {
      ruta <- obtener_ruta_buffer()
      if (!file.exists(ruta)) return(data.frame())

      # Lectura segura controlando colisiones de I/O en Kubernetes por escritura masiva
      tryCatch({
        df <- fread(ruta, header = TRUE, stringsAsFactors = FALSE)
        if (nrow(df) == 0) return(data.frame())
        tail(df, 800)
      }, error = function(e) {
        return(data.frame()) # Devuelve estructura vacía si pilla el archivo a medio escribir
      })
    }
  )

  # VALUE BOXES DE LA ZONA SUPERIOR (KPIs)
  output$kpi_total_peticiones <- renderValueBox({
    df <- datos_stream_raw()
    total <- if(is.null(df) || nrow(df) == 0) 0 else nrow(df)
    valueBox(total, "Peticiones en Buffer Actual", icon = icon("chart-line"), color = "aqua")
  })

  output$kpi_errores_criticos <- renderValueBox({
    df <- datos_stream_raw()
    conteo_errores <- 0
    if(!is.null(df) && nrow(df) > 0) {
      conteo_errores <- df %>% filter(as.numeric(Codigo_HTTP) >= 400) %>% nrow()
    }
    valueBox(conteo_errores, "Anomalías/Errores Detectados", icon = icon("exclamation-triangle"), color = "red")
  })

  output$kpi_trafico_seg <- renderValueBox({
    df <- datos_stream_raw()
    volumen <- 0
    if(!is.null(df) && nrow(df) > 0 && "Tamanio" %in% colnames(df)) {
      volumen <- sum(as.numeric(df$Tamanio), na.rm = TRUE) / 1024
    }
    valueBox(paste0(round(volumen, 1), " KB"), "Volumen de Carga de Red", icon = icon("cloud-download-alt"), color = "yellow")
  })

  # RENDERIZADO ASOCIADO A realtime/charts_realtime.R
  output$stream_plot_tiempo    <- renderPlotly({ req(datos_stream_raw()); plot_peticiones_tiempo(datos_stream_raw()) })
  output$stream_plot_codigos   <- renderPlotly({ req(datos_stream_raw()); plot_errores_activos(datos_stream_raw()) })
  output$stream_plot_ips       <- renderPlotly({ req(datos_stream_raw()); plot_top_ips_realtime(datos_stream_raw()) })
  output$stream_plot_banda     <- renderPlotly({ req(datos_stream_raw()); plot_ancho_banda(datos_stream_raw()) })
  output$stream_plot_recursos  <- renderPlotly({ req(datos_stream_raw()); plot_recursos_activos(datos_stream_raw()) })

  # Handlers de descarga
  output$descargar_csv <- downloadHandler(
    filename = function() { paste("logs_limpios_", Sys.Date(), ".csv", sep="") },
    content = function(file) { file.copy("/app/shared/logs_realtime_acumulados.csv", file) }
  )
}

shinyApp(ui, server)
