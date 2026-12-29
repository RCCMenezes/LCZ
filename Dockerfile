FROM python:3.11-slim

ENV DEBIAN_FRONTEND=noninteractive

# ===============================
# Dependências Linux (geoespacial + compilação)
# ===============================
RUN apt-get update && apt-get install -y \
    r-base \
    r-base-dev \
    git \
    libudunits2-dev \
    libgdal-dev \
    libproj-dev \
    libgeos-dev \
    libssl-dev \
    libcurl4-openssl-dev \
    libxml2-dev \
    cmake \
    make \
    g++ \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

# ===============================
# Diretório de trabalho
# ===============================
WORKDIR /app

# ===============================
# Python
# ===============================
COPY requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir -r requirements.txt

# ===============================
# R packages (ordem correta), com as versões testadas:
# CRAN de 01/03/2026 e LCZ4r 0.1.0. Com o osmdata 0.4.1
# (mais recente) a aplicação não encontra nenhuma cidade.
# ===============================
RUN echo "options(repos = c(CRAN = 'https://packagemanager.posit.co/cran/2026-03-01'), timeout = 600, Ncpus = 4)" > /etc/R/Rprofile.site && \
    R -e "install.packages(c('remotes','units','sf','stars','terra'))" && \
    R -e "install.packages(c('tidyterra','gstat','automap'))" && \
    R -e "remotes::install_github('ByMaxAnjos/LCZ4r@bc4f4fc484716107f40896dcfd440a1512e07589', upgrade='never')" && \
    R -e "library(LCZ4r); stopifnot(packageVersion('osmdata') == '0.3.0')"

# ===============================
# Aplicação (no fim: mudar o código não reinstala os pacotes)
# ===============================
COPY app.py /app/app.py
COPY r_scripts /app/r_scripts
COPY exemplos /app/exemplos

# ===============================
# Porta do Gradio
# ===============================
EXPOSE 7860

# ===============================
# Entrypoint
# ===============================
CMD ["python", "app.py"]
