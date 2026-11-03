#!/bin/bash
#SBATCH --time=0:45:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snippy
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/logFiles/1b_snippy_run_on_outgroups/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/logFiles/1b_snippy_run_on_outgroups/error_%J.e

#2 individual snippy runs on outgroups with same isolate as reference fasta as in 2a_snippy_multi_run_on_isolates_w_fasta.sh

set -euo pipefail

#environment 
SNIPPY_ENV="snippyAMR"

#dirs
#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step6_MKtest"
OUTPUTDIR="${WORKDIR}/output/1b_snippy_run_on_outgroups/albertii_outgroup1"

#snippy will make the outputdir
#mkdir -p ${OUTPUTDIR}

#input
#reference genome in fasta format
REFERENCE_FASTA="${PROJDIR}/files/fasta_per_heifer/1527.fasta"

#e.albertii
OUTGROUP1_FASTA="${PROJDIR}/input/e_albertii_ASM1690475v2/GCF_016904755.1/cds_from_genomic.fna"

#kinda like running in the terminal;
#path to where my conda lives:
CONDA_BASE="${CONDA_BASE:-$HOME/miniconda3}"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || CONDA_BASE="$HOME/miniforge3"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || { echo "conda.sh not found" >&2; exit 1; }
source "${CONDA_BASE}/etc/profile.d/conda.sh"

#activate snippy environment
conda activate ${SNIPPY_ENV}

#run snippy
#outgroup1 run
snippy --outdir ${OUTPUTDIR} \
    --ref ${REFERENCE_FASTA} \
    --ctgs ${OUTGROUP1_FASTA}



