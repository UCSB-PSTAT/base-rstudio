FROM quay.io/jupyter/r-notebook:latest


LABEL maintainer="LSIT Systems <lsitops@ucsb.edu>"

USER root
RUN apt update -qq && \
    apt install software-properties-common -y && \
    apt update -qq && \
    apt upgrade -y && \
    apt install -y \
        jq \
        lsof \
        less \
        libapparmor1 \
        libtiff5-dev \
        libfftw3-dev \
        libcairo2-dev \
        libx11-dev \
        x11-utils \
        psmisc \
        libclang-dev \
        gfortran \
        libglpk-dev \
        libv8-dev \
        libssh2-1-dev \
        git \
        git-lfs \
        curl \
        libuser \
        libuser1-dev \
        libpq-dev \
        rrdtool \  
        build-essential \
        libxml2-dev \
        libcurl4-openssl-dev \
        libssl-dev \
        build-essential \
        cmake \
        libnlopt-dev \
        libboost-all-dev \
        wget \
        lmodern && \

## Install rstudio from source package
    R_STUDIO_VERSION=$(curl https://api.github.com/repos/rstudio/rstudio/tags 2>/dev/null | jq -r '.[0].name' | sed 's,+,-,g;s,v,,g') && \
    wget https://download1.rstudio.org/electron/jammy/amd64/rstudio-${R_STUDIO_VERSION}-amd64.deb && \
    wget https://download2.rstudio.org/server/jammy/amd64/rstudio-server-${R_STUDIO_VERSION}-amd64.deb && \
    apt install ./rstudio*.deb -yq && apt-get clean && rm -f ./rstudio*.deb && \
    apt-get clean 

COPY patch_python_types.py /tmp/patch_python_types.py
RUN conda run pip --no-cache-dir install 'jupyter-ai<3.0' langchain-openai openai && \
    python3 /tmp/patch_python_types.py \
    /opt/conda/lib/python3.14/site-packages/jupyter_ai \
    /opt/conda/lib/python3.14/site-packages/langchain \
    /opt/conda/lib/python3.14/site-packages/langchain_community \
    /opt/conda/lib/python3.14/site-packages/langchain_core && \
    rm /tmp/patch_python_types.py


# Consolidate Conda Installations (Python + R Packages plus any of their configs)
RUN mamba install -y -c conda-forge --freeze-installed \
    imagemagick\
    jupyterlab-git\
    #jupyter-rsession-proxy\ #Need to pip install from git to avoid 500 errors.
    jupyter-server-proxy\
    libwebp\
    matplotlib\
    nbgitpuller\
    numpy\
    pandas\
    udunits2\
    r-pak &&\
    conda clean -afy &&\
    jupyter server extension enable --py nbgitpuller --sys-prefix &&\
    chown -R $NB_USER:$NB_GID /home/jovyan &&\
    /usr/local/bin/fix-permissions "${CONDA_DIR}" || true

RUN chmod 777 /var/run/rstudio-server && chmod +t /var/run/rstudio-server

RUN R -e "dotR <- file.path(Sys.getenv('HOME'), '.R'); if(!file.exists(dotR)){ dir.create(dotR) }; Makevars <- file.path(dotR, 'Makevars'); if (!file.exists(Makevars)){  file.create(Makevars) }; cat('\nCXX14FLAGS=-O3 -fPIC -Wno-unused-variable -Wno-unused-function', 'CXX14 = g++ -std=c++1y -fPIC', 'CXX = g++', 'CXX11 = g++', 'CC = gcc','FC = /usr/bin/gfortran', file = Makevars, sep = '\n', append = TRUE)"

RUN pip install nbgitpuller && \
    jupyter server extension enable --py nbgitpuller --sys-prefix 

RUN conda install -y -c conda-forge libwebp

RUN conda install -y -c conda-forge --freeze-installed jupyter-server-proxy jupyter-rsession-proxy udunits2 imagemagick pandas numpy r-igraph && \
    conda clean --all

# Add the conda lib path for RStudio
RUN echo "rsession-ld-library-path=/opt/conda/lib" >> /etc/rstudio/rserver.conf

RUN pip install matplotlib openai "jupyter-ai[all]<3.0.0"

RUN R -e "install.packages(c('usethis','covr','httr','roxygen2','rversions','imager','patchwork','littler', 'docopt','httr','WDI', 'faraway', 'boot', 'car', 'pscl', 'vcd', 'stargazer', 'effsize', 'Rmisc', 'tidyverse', 'brms', 'rstan', 'pak', 'ottr'), repos = 'https://cloud.r-project.org/', Ncpus = parallel::detectCores())"

RUN R -e "pak::pak('bradleyboehmke/harrypotter')"

RUN R -e "pak::pak('gbm-developers/gbm3')"

RUN /usr/local/bin/fix-permissions "${CONDA_DIR}" || true

USER $NB_USER

RUN git lfs install
