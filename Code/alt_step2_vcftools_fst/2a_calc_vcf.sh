#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=32gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=calc_vcf
#SBATCH --output=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/2a_calc_vcf/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/2a_calc_vcf/error_%J.e
#SBATCH --partition=pibu_el8

#change --output, --error up above;
#change workdir, output_dir, VCF down below
#change window size and step size down below if applicable
#alter comparisons as needed

#2a_calc_vcf
set -euo pipefail

WORKDIR="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"
OUTPUT_DIR="${WORKDIR}/output/2a_calc_vcf"

mkdir -p $OUTPUT_DIR

#bgzipped VCF file
DIPLOID_VCF="${WORKDIR}/output/1a_convert_haploid_to_diploid/converted_to_diploid_vcf"

POP_FOLDER_strains_gene_sus="/data/users/aikiror/AMR/Code/step2/metadata_VCF_list/strains_gene_sus_list"
POP_FILE_AMP_CHL_SMN="${POP_FOLDER_strains_gene_sus}/AMP_CHL_SMN.pop"
POP_FILE_SMN_TET_no_ARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_no_ARG.pop"
POP_FILE_SMN_TET_wARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_wARG.pop"
POP_FILE_sus="${POP_FOLDER_strains_gene_sus}/susceptible.pop"
#load vcftools module
module load VCFtools/0.1.16-GCC-10.3.0 

window_size=50000
window_step=25000

#SMN-TET comparison noARG vs wARG
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --fst-window-size ${window_size} \
    --fst-window-step ${window_step} \
    --out ${OUTPUT_DIR}/fst_SMN_TETnoARG_vs_SMNTETwARG

#SMN-TET noARG vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --fst-window-step ${window_step} \
    --out ${OUTPUT_DIR}/fst_SMN_TETnoARG_vs_sus

#SMN-TET noARG vs AMP-CHL-SMN
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --fst-window-size ${window_size} \
    --fst-window-step ${window_step} \
    --out ${OUTPUT_DIR}/fst_SMN_TETnoARG_vs_AMP_CHL_SMN

#SMN-TET wARG vs AMP-CHL-SMN
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --fst-window-size ${window_size} \
    --fst-window-step ${window_step} \
    --out ${OUTPUT_DIR}/fst_SMN_TETwARG_vs_AMP_CHL_SMN

#AMP-SMN-CHL vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --fst-window-step ${window_step} \
    --out ${OUTPUT_DIR}/fst_AMP_CHL_SMN_vs_sus   

#SMN-TET wARG vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --fst-window-step ${window_step} \
    --out ${OUTPUT_DIR}/fst_SMN_TETwARG_vs_sus