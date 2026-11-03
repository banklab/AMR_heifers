#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=vcfEffOnePerLine
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/3c_vcfEffOnePerLine/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/3c_vcfEffOnePerLine/error_%J.e

#this script splits multi-annotation variants onto one line each before extracting the fields
set -euo pipefail
SNIPPY_ENV="snippyAMR"

#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step3_variant_calling_and_annotation"
SNP_EFF_DIR="${WORKDIR}/output/3a_snpEff"

ANNOTATED_VCF="${SNP_EFF_DIR}/core_annotated.vcf"

OUTPUTDIR="${WORKDIR}/output/3c_vcfEffOnePerLine"
mkdir -p ${OUTPUTDIR}

cd ${OUTPUTDIR}

#kinda like running in the terminal;
#path to where conda lives:
CONDA_BASE="${CONDA_BASE:-$HOME/miniconda3}"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || CONDA_BASE="$HOME/miniforge3"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || { echo "conda.sh not found" >&2; exit 1; }
source "${CONDA_BASE}/etc/profile.d/conda.sh"

####NEED TO PLUG IN OWN PATH TO FILE
VCF_EFF_SCRIPT="/home/${USER}/miniconda3/pkgs/snpeff-5.0-hdfd78af_3/share/snpeff-5.0-3/scripts/vcfEffOnePerLine.pl"

echo "Using: ${VCF_EFF_SCRIPT}"

#activate snippy environment
conda activate ${SNIPPY_ENV}

#perl splits the ANN field so each annotation gets its own line
cat ${ANNOTATED_VCF} | perl ${VCF_EFF_SCRIPT} | SnpSift extractFields - CHROM POS REF ALT "ANN[*].EFFECT" "ANN[*].IMPACT" "ANN[*].GENE" "ANN[*].HGVS_C" "ANN[*].HGVS_P" \
    > one_per_line_snpeff_variants_clean.tsv

perl ${VCF_EFF_SCRIPT} < ${ANNOTATED_VCF} > core_annotated_one_per_line.vcf

echo "Wrote $(wc -l < one_per_line_snpeff_variants_clean.tsv) rows to ${OUTPUTDIR}/one_per_line_snpeff_variants_clean.tsv"