#!/bin/bash
#SBATCH --time=0:45:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snippy_multi
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/logFiles/1a_snippy_multi_run_on_isolates_w_fasta/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/logFiles/1a_snippy_multi_run_on_isolates_w_fasta/error_%J.e

#/data/users/aikiror/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/1a_snippy_multi_run_on_isolates_w_fasta.sh
#snippy multi - run on multiple isolates, with one of the isolate genomes as the reference fasta
set -euo pipefail
cpu_for_script=10

#environment 
SNIPPY_ENV="snippyAMR"

#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step6_MKtest"
OUTPUTDIR="${WORKDIR}/output/1a_snippy_multi_run_on_isolates_w_fasta"

mkdir -p ${OUTPUTDIR}

#input
#reference genome in fasta format
REFERENCE_FASTA="${PROJDIR}/files/fasta_per_heifer/1527.fasta"

#snippy list of isolates
SNIPPY_LIST="${PROJDIR}/step3_variant_calling_and_annotation/output/1b_generate_snippy_sample_list/snippy_sample_list.tab"

#kinda like running in the terminal;
#path to where my conda lives:
CONDA_BASE="${CONDA_BASE:-$HOME/miniconda3}"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || CONDA_BASE="$HOME/miniforge3"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || { echo "conda.sh not found" >&2; exit 1; }
source "${CONDA_BASE}/etc/profile.d/conda.sh"

#activate snippy environment
conda activate ${SNIPPY_ENV}

#run snippy
snippy-multi ${SNIPPY_LIST} \
    --ref ${REFERENCE_FASTA} \
    --cpus ${cpu_for_script} > "${OUTPUTDIR}/snippy_multi_run_me.sh"


#run generated script
cd ${OUTPUTDIR}

#adding snippyAMR binaries to path so that generated script will have access to it as well
export PATH="${CONDA_BASE}/envs/${SNIPPY_ENV}/bin:${PATH}"

bash ${OUTPUTDIR}/snippy_multi_run_me.sh