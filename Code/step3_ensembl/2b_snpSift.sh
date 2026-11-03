#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snpSift
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step3_ensembl/logFiles/2b_snpSift/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step3_ensembl/logFiles/2b_snpSift/error_%J.e

#/data/users/aikiror/AMR/Code/step3_ensembl/2b_snpSift.sh

SNIPPY_ENV="snippyAMR"

WORKDIR="/data/users/aikiror/AMR/Code"
OUTPUTDIR="${WORKDIR}/step3_ensembl/output/2b_snpSift"
SNP_EFF_DIR="${WORKDIR}/step3_ensembl/output/2a_snpEff"

mkdir -p ${OUTPUTDIR}

source /home/aikiror/miniconda3/etc/profile.d/conda.sh

conda activate ${SNIPPY_ENV} #snpSift is installed in the snippyAMR environment

SnpSift extractFields ${SNP_EFF_DIR}/core_annotated.vcf \
    CHROM POS REF ALT 'ANN[*].EFFECT' 'ANN[*].IMPACT' 'ANN[*].GENE' 'ANN[*].HGVS_C' 'ANN[*].HGVS_P' \
    > ${OUTPUTDIR}/snpeff_variants.tsv