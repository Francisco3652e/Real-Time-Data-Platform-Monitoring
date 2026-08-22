FROM rocker/tidyverse

RUN R -e "install.packages(c('jsonlite', 'shiny', 'shinydashboard', 'DT','data.table', 'stringr', 'plotly'))"

WORKDIR /app

COPY . /app

# Exponer los puertos
EXPOSE 3838

# Formato JSON con corchetes: Protege el signo de '$' para que Linux no lo toque
CMD ["R", "-e", "shiny::runApp('app_web.R', host='0.0.0.0', port=3838)"]
