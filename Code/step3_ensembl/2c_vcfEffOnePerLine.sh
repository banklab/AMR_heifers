#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=vcfEffOnePerLine
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step3_ensembl/logFiles/2c_vcfEffOnePerLine/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step3_ensembl/logFiles/2c_vcfEffOnePerLine/error_%J.e

set -euo pipefail

SNIPPY_ENV="snippyAMR"

WORKDIR="/data/users/aikiror/AMR/Code"
ANNOTATED_VCF_DIR="${WORKDIR}/step3_ensembl/output/2a_snpEff"
ANNOTATED_VCF="${ANNOTATED_VCF_DIR}/core_annotated.vcf"

OUTPUTDIR="${WORKDIR}/step3_ensembl/output/2c_vcfEffOnePerLine"
mkdir -p ${OUTPUTDIR}

cd ${OUTPUTDIR}

source /home/aikiror/miniconda3/etc/profile.d/conda.sh

VCF_EFF_SCRIPT="/home/aikiror/miniconda3/pkgs/snpeff-5.0-hdfd78af_3/share/snpeff-5.0-3/scripts/vcfEffOnePerLine.pl"

#activate snippy environment
conda activate ${SNIPPY_ENV}

cat ${ANNOTATED_VCF} | perl ${VCF_EFF_SCRIPT} | SnpSift extractFields - CHROM POS REF ALT "ANN[*].EFFECT" "ANN[*].IMPACT" "ANN[*].GENE" "ANN[*].HGVS_C" "ANN[*].HGVS_P" \
    > snpeff_variants_clean.tsv