#!/usr/bin/env bash

#to run: bash 0a_set_up_MKado.sh

set -euo pipefail

PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step6_MKtest"
ENV_YAML="${PROJDIR}/environment_setup/MKado_environment.yml"
ENV_NAME="mkadoAMR"

#module-provided Python (SciPy-bundle) leaks into the env via PYTHONPATH and makes
#pip try to uninstall numpy from a read-only module directory. Clear it.
module purge 2>/dev/null || true
unset PYTHONPATH

#kinda like running in the terminal;
#path to where conda lives:
#resolved rather than hardcoded, so another user's install is found too
CONDA_BASE="${CONDA_BASE:-$HOME/miniconda3}"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || CONDA_BASE="$HOME/miniforge3"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || { echo "conda.sh not found" >&2; exit 1; }
source "${CONDA_BASE}/etc/profile.d/conda.sh"

#create conda environment
if conda env list | awk '{print $1}' | grep -qx "${ENV_NAME}"; then
    echo "Environment '${ENV_NAME}' already exists — skipping creation."
else
    conda env create -f "${ENV_YAML}"
fi

#activate conda environment
conda activate ${ENV_NAME}

#check versions of python and mkado
echo "--- Python version ---"
python --version
 
echo "--- MKado version ---"
mkado --version

