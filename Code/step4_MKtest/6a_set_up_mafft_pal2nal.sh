#!/bin/bash
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --time=0:15:00
#SBATCH --job-name=set_up_mafft_pal2nal
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/6a_set_up_mafft_pal2nal/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/6a_set_up_mafft_pal2nal/error_%J.e
#SBATCH --partition=pibu_el8

#/data/users/aikiror/AMR/Code/step4_MKtest/1a_set_up_MKado
#/data/users/aikiror/AMR/Code/step4_MKtest/6a_set_up_mafft_pal2nal.sh
#sets up environment

set -euo pipefail

CONDA="/home/aikiror/miniconda3/etc/profile.d/conda.sh"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"
OUTPUTDIR="$WORKDIR/output/6a_set_up_mafft_pal2nal"
mkdir -p ${OUTPUTDIR}

#location of conda 
source ${CONDA}

#with version of python and mkado that will be utilized here
ENV_FILE="$WORKDIR/6a_mafft_pal2nal_environment.yml"
#will include all other dependencies mkado utilizes
FINAL_ENV_FILE="$OUTPUTDIR/mafft_pal2nal_final_env.txt"

#create conda environment
conda env create -f ${ENV_FILE}

#activate conda environment
conda activate seqtools

#check versions of python and mkado
echo "--- mafft version ---"
mafft --version
 
echo "--- pal2nal version ---"
pal2nal.pl 2>&1 | head -n 3   # pal2nal.pl has no --version flag; this just confirms it runs

conda list --explicit > "$FINAL_ENV_FILE" 2>/dev/null || conda list > "$FINAL_ENV_FILE"
pip freeze >> "$FINAL_ENV_FILE"
 
echo ""
echo "Environment 'seqtools' created and verified."
echo "Resolved package list written to ${FINAL_ENV_FILE} — commit this alongside"
echo "${ENV_FILE} so the exact environment can be reconstructed later."

