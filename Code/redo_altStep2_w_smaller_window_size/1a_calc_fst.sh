#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=32gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=fst
#SBATCH --output=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/1a_calc_fst/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/1a_calc_fst/error_%J.e
#SBATCH --partition=pibu_el8

#calculating fst with window size of 25000bp and no overlap between windows
set -euo pipefail

#window_size=30000
#window_size=25000
window_size=20000
#window_size=10000
#window_size=5000


WORKDIR="/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size"
OUTPUT_DIR="${WORKDIR}/output/1a_calc_fst_${window_size}bp"

mkdir -p $OUTPUT_DIR

#bgzipped VCF file from alt_step2_vcftools_fst 
DIPLOID_VCF="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/1a_convert_haploid_to_diploid/converted_to_diploid_vcf"

#pop files for the different comparisons - based on resistance phenotype
POP_FOLDER_strains_gene_sus="/data/users/aikiror/AMR/Code/step2/metadata_VCF_list/strains_gene_sus_list"
POP_FILE_AMP_CHL_SMN="${POP_FOLDER_strains_gene_sus}/AMP_CHL_SMN.pop"
POP_FILE_SMN_TET_no_ARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_no_ARG.pop"
POP_FILE_SMN_TET_wARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_wARG.pop"
POP_FILE_sus="${POP_FOLDER_strains_gene_sus}/susceptible.pop"
#load vcftools module
module load VCFtools/0.1.16-GCC-10.3.0 



#SMN-TET comparison noARG vs wARG
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --fst-window-size ${window_size} \
    --out ${OUTPUT_DIR}/SMN_TETnoARG_vs_SMNTETwARG

#SMN-TET noARG vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --out ${OUTPUT_DIR}/SMN_TETnoARG_vs_sus

#SMN-TET noARG vs AMP-CHL-SMN
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --fst-window-size ${window_size} \
    --out ${OUTPUT_DIR}/SMN_TETnoARG_vs_AMP_CHL_SMN

#SMN-TET wARG vs AMP-CHL-SMN
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --fst-window-size ${window_size} \
    --out ${OUTPUT_DIR}/SMN_TETwARG_vs_AMP_CHL_SMN

#AMP-SMN-CHL vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --out ${OUTPUT_DIR}/SMN_TETwARG_vs_sus   

#SMN-TET wARG vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --out ${OUTPUT_DIR}/SMN_TETwARG_vs_sus