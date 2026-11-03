#!/usr/bin/env bash

#to run: bash 0a_setup_snippyAMR_env.sh

set -euo pipefail

PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step3_variant_calling_and_annotation"
ENV_YAML="${PROJDIR}/environment_setup/snippyAMR_environment.yml"
ENV_NAME="snippyAMR"

# conda base is user-specific
CONDA_BASE="$(conda info --base)"
source "${CONDA_BASE}/etc/profile.d/conda.sh"

if conda env list | awk '{print $1}' | grep -qx "${ENV_NAME}"; then
    echo "Environment '${ENV_NAME}' already exists — skipping creation."
else
    conda env create -f "${ENV_YAML}"
fi

# verify rather than assume
conda activate "${ENV_NAME}"
snippy --version
snippy-core --version