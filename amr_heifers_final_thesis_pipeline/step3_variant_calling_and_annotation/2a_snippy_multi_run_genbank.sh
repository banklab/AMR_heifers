#!/bin/bash
#SBATCH --time=0:45:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snippy_multi
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/2a_snippy_multi_run_genbank/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/2a_snippy_multi_run_genbank/error_%J.e

#variant calling with snippy-multi using genbank reference genome

#environment - run 0a_set_up_snippy.sh first to set up snippy environment
set -euo pipefail
SNIPPY_ENV="snippyAMR"

#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step3_variant_calling_and_annotation"
OUTPUTDIR="${WORKDIR}/output/2a_snippy_multi_run_genbank"

mkdir -p ${OUTPUTDIR}

#input
#snippy list of isolates
SNIPPY_LIST="${WORKDIR}/output/1b_generate_snippy_sample_list/snippy_sample_list.tab"

#genbak of reference genome:
REF_GENBANK="${PROJDIR}/files/annotation_output_w_gff/annotation_output_1527/1527.gbk"

#kinda like running in the terminal;
#path to where conda lives:
CONDA_BASE="${CONDA_BASE:-$HOME/miniconda3}"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || CONDA_BASE="$HOME/miniforge3"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || { echo "conda.sh not found" >&2; exit 1; }
source "${CONDA_BASE}/etc/profile.d/conda.sh"

#activate snippy environment
conda activate ${SNIPPY_ENV}

#run snippy
snippy-multi ${SNIPPY_LIST} \
    --ref ${REF_GENBANK} \
    --cpus 10 > "${OUTPUTDIR}/snippy_multi_run_me.sh"

#change dir to where the generated script is
cd ${OUTPUTDIR}

#adding snippyAMR binaries to path so that generated script will have access to it as well
export PATH="${CONDA_BASE}/envs/${SNIPPY_ENV}/bin:${PATH}"

#run generated script
bash ${OUTPUTDIR}/snippy_multi_run_me.sh

# snippy-multi --help
# SYNOPSIS
#     Automatically run Snippy on a set of isolates
# USAGE
#     snippy-multi <isolates.tab> [snippy_options ...]
# ISOLATES
#     Tab separated file can take PE reads, SE reads, or contigs.
#       <ID> <tab> <R1.f[ast]q[.gz]> <tab> <R2.f[ast]q[.gz]>
#       <ID> <tab> <SE.f[ast]q[.gz]>
#       <ID> <tab> <contigs.[fa,fasta.fna]
#     Lines beginning with '#' will be ignored.
# HOMEPAGE
#     http://github.com/tseemann/snippy