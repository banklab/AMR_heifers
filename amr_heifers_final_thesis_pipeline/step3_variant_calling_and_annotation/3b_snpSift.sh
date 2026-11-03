#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snpSift
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/3b_snpSift/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/3b_snpSift/error_%J.e

#this script flattens the snpEff-annotated core VCF into a tab-separated table,
#one row per variant with the ANN fields pulled out into columns
set -euo pipefail
SNIPPY_ENV="snippyAMR"

#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step3_variant_calling_and_annotation"
OUTPUTDIR="${WORKDIR}/output/3b_snpSift"

#annotated VCF produced by 3a_snpEff
SNP_EFF_DIR="${WORKDIR}/output/3a_snpEff"

mkdir -p ${OUTPUTDIR}

#kinda like running in the terminal;
#path to where conda lives:
CONDA_BASE="${CONDA_BASE:-$HOME/miniconda3}"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || CONDA_BASE="$HOME/miniforge3"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || { echo "conda.sh not found" >&2; exit 1; }
source "${CONDA_BASE}/etc/profile.d/conda.sh"

conda activate ${SNIPPY_ENV} #snpSift is installed in the snippyAMR environment

#extract the annotation fields into columns.
#ANN[*] takes every annotation per variant, so rows are ragged - one variant can
#carry several effects, comma-separated within a field. vcfEffOnePerLine.pl needed
SnpSift extractFields ${SNP_EFF_DIR}/core_annotated.vcf \
    CHROM POS REF ALT 'ANN[*].EFFECT' 'ANN[*].IMPACT' 'ANN[*].GENE' 'ANN[*].HGVS_C' 'ANN[*].HGVS_P' \
    > ${OUTPUTDIR}/snpeff_variants.tsv

echo "Wrote $(wc -l < ${OUTPUTDIR}/snpeff_variants.tsv) rows to ${OUTPUTDIR}/snpeff_variants.tsv"
echo "This may have multiple effects per line, run 3c_vcfEffOnePerLine.sh next"