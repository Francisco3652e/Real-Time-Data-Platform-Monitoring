# Real-Time Data Platform Monitoring

Proyecto académico de una plataforma de monitoreo y limpieza de datos, diseñada para procesar dos tipos de fuentes: **logs estáticos** (archivos cargados manualmente) y **tráfico en tiempo real** de un servidor web (Nginx), con despliegue orientado a Kubernetes (Minikube).

## Tecnologías

`R` · `Shiny` · `Docker` · `Kubernetes (Minikube)` · `Nginx` (como fuente de logs) · Balanceo de carga con réplicas de pods

## Objetivo

Explorar el monitoreo de infraestructura web mediante la recolección, limpieza, visualización y descarga de datos de logs, combinando:

- **Análisis estático:** parsing y limpieza de archivos de logs ya generados para su proxima descarga en archivos csv o json.
- **Análisis en tiempo real:** recolección continua de tráfico desde Nginx para su procesamiento y visualización.
- **Contenerización y orquestación:** despliegue del servicio mediante Docker y Kubernetes (probado localmente con Minikube).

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

Para el pipeline de **tiempo real**, el `deployment.yml` definía **3 réplicas** del pod, de forma que la recolección y procesamiento del tráfico de Nginx no dependiera de una sola instancia. El `Service` de Kubernetes se encargaba de distribuir (balancear) las peticiones entrantes entre los 3 pods, evitando que uno solo concentrara toda la carga.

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


## Limitaciones y aprendizajes

Este proyecto fue un ejercicio de aprendizaje, no una implementación productiva. Documento aquí las limitaciones honestamente:

- **No estaba familiarizado con R** al momento de desarrollarlo, por lo que buena parte del código fue generado con asistencia de IA. Esto me permitió avanzar en la lógica del proyecto, pero también dificultó separar responsabilidades correctamente entre módulos: a pesar de haber dividido el proyecto en archivos por función (`parser_logs.R`, `cleaning.R`, `collector_nginx.R`, etc.), gran parte de la lógica terminó concentrada en pocas funciones extensas en vez de estar realmente modularizada.
- El pipeline de **tiempo real no llegó a estabilizarse por completo** dentro del clúster de Minikube.
- **Aprendizaje clave:** la importancia de diseñar la arquitectura de módulos *antes* de escribir código (incluso con ayuda de IA), para evitar que la lógica se concentre en un solo punto en vez de distribuirse según la separación de responsabilidades planeada.
