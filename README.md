# Real-Time Data Platform Monitoring

Plataforma de análisis y monitoreo de logs desarrollada en R Shiny, desplegada en Kubernetes (Minikube) con 3 réplicas concurrentes para alta disponibilidad. Procesa dos tipos de fuentes: logs estáticos (archivos cargados manualmente) y tráfico en tiempo real de un servidor Nginx.

## Tecnologías

`R` · `Shiny` · `Docker` · `Kubernetes (Minikube)` · `Nginx` (como fuente de logs) · Balanceo de carga con réplicas de pods

## Qué hace

## Módulo estático
Ingesta de archivos de log (Apache/Nginx) de hasta 5 GB desde la interfaz web.
Procesamiento por bloques de 50,000 líneas con expresiones regulares, evitando saturar la memoria del pod.
Vista previa de las primeras 15,000 filas estructuradas (respuesta en menos de 1 segundo).
Exportación de datos limpios en CSV y JSON, con filtrado dinámico de columnas.
Motor heurístico que sugiere automáticamente el tipo de gráfico (líneas de tendencia, mapa de calor, barras, histograma) según las variables seleccionadas.

## Módulo en tiempo real
Un colector en R monitorea de forma incremental el log de un servidor Nginx local.
Los eventos se consolidan en un volumen compartido (hostPath de Minikube), leído simultáneamente por las 3 réplicas del clúster.
El dashboard se actualiza en vivo (peticiones en buffer, anomalías detectadas, volumen de red, IPs más activas, distribución de códigos HTTP).
Validado con pruebas de estrés vía scripts en Bash que simulan ráfagas de tráfico con curl  contra una app web real .

## Arquitectura

```
                 ┌───────────────────────┐
                 │      app_web.R        │  ← Interfaz web (Shiny)
                 └───────────┬───────────┘
                             │
        ┌────────────────────┴────────────────────┐
        │                                          │
┌───────▼────────┐                        ┌────────▼────────┐
│ modulos/static  │                        │ modulos/realtime │
│ (logs cargados) │                        │ (tráfico Nginx)  │
├─────────────────┤                        ├──────────────────┤
│ parser_logs.R   │                        │ collector_nginx.R│
│ cleaning.R      │                        │ receiver.R       │
│ charts.R        │                        │ processor.R      │
│ export.R        │                        │ exporter.R       │
│ preview.R       │                        │ charts.R         │
└─────────────────┘                        └──────────────────┘
         |___________________|_______________________| 
                   ┌─────────▼─────────┐
                   │ shared/           │
                   │ logs_realtime_    │
                   │ acumulados.csv    │
                   └───────────────────┘
```

Despliegue contenerizado mediante `Dockerfile`, `deployment.yml` y `service.yml` para orquestación en Kubernetes (con Minikube).

Diseño para réplicas efímeras: dado que los pods de Kubernetes no comparten memoria entre sí de forma nativa, la lógica se construyó con funciones reactivas puras y lectura desde disco. En el módulo estático, el balanceador delega cada carga de archivo a un pod específico que procesa y guarda el resultado localmente. En el módulo de tiempo real, todos los pods montan el mismo volumen compartido (hostPath), por lo que sin importar a cuál pod redirija Kubernetes la sesión, todas las réplicas leen el mismo buffer y muestran datos consistentes.

## Estructura del repositorio

```
.
├── app_web.R                          # Interfaz principal (Shiny)
├── assets/
│   └── styles.css                     # Estilos de la interfaz
├── deployment.yml                     # Manifiesto de despliegue (Kubernetes)
├── service.yml                        # Manifiesto de servicio (Kubernetes)
├── Dockerfile                         # Imagen del contenedor
├── modulos/
│   ├── realtime/                      # Pipeline de datos en tiempo real
│   │   ├── collector_nginx.R          # Recolección de tráfico desde Nginx
│   │   ├── receiver.R                 # Recepción de datos entrantes
│   │   ├── processor.R                # Procesamiento/transformación
│   │   ├── exporter.R                 # Exportación de resultados
│   │   └── charts.R                   # Visualización en tiempo real
│   └── static/                        # Pipeline de logs estáticos
│       ├── parser_logs.R              # Parsing de archivos de log
│       ├── cleaning.R                 # Limpieza de datos crudos
│       ├── export.R                   # Exportación de datos limpios
│       ├── preview.R                  # Vista previa de resultados
│       └── charts.R                   # Visualización de logs estáticos
├── shared/
│   └── logs_realtime_acumulados.csv   # Datos acumulados compartidos
└── README.md
```


## Aprendizajes

Al no tener experiencia previa con R, parte del desarrollo se apoyó en asistencia de IA para acelerar la curva de aprendizaje del lenguaje. El mayor aprendizaje técnico fue diseñar la arquitectura pensando en las restricciones reales de Kubernetes (pods efímeros, sin memoria compartida nativa) antes de escribir el código de cada módulo, en vez de adaptarlo después — eso fue lo que permitió que las 3 réplicas mostraran datos consistentes en el módulo de tiempo real.
