#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=32gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=pi
#SBATCH --output=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/1b_calc_stats_pi/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/1b_calc_stats_pi/error_%J.e
#SBATCH --partition=pibu_el8

#1b_calc_stats_pi
set -euo pipefail

#window_size=30000
#window_size=25000
window_size=20000
#window_size=10000
#window_size=5000

WORKDIR="/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size"
OUTPUT_DIR="${WORKDIR}/output/1b_calc_stats_pi_${window_size}bp"

VCF_INFO_FOLDER="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"

mkdir -p $OUTPUT_DIR

#bgzipped VCF file
DIPLOID_VCF="${VCF_INFO_FOLDER}/output/1a_convert_haploid_to_diploid/converted_to_diploid_vcf"

#vcfs by population generated in 3a_separate_vcf_by_pop.sh
VCFS_BY_POP_FOLDER="${VCF_INFO_FOLDER}/output/3a_separate_vcf_by_pop"

VCF_AMP_CHL_SMN="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_AMP_CHL_SMN.vcf.gz"
VCF_SMN_TET_no_ARG="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_SMN_TET_no_ARG.vcf.gz"
VCF_SMN_TET_wARG="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_SMN_TET_wARG.vcf.gz"
VCF_sus="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_susceptible.vcf.gz"

#load vcftools module
module load VCFtools/0.1.16-GCC-10.3.0 

#pi

vcftools --gzvcf ${VCF_AMP_CHL_SMN} \
    --window-pi ${window_size} \
    --out ${OUTPUT_DIR}/AMP_CHL_SMN

vcftools --gzvcf ${VCF_SMN_TET_no_ARG} \
    --window-pi ${window_size} \
    --out ${OUTPUT_DIR}/SMN_TET_no_ARG

vcftools --gzvcf ${VCF_SMN_TET_wARG} \
    --window-pi ${window_size} \
    --out ${OUTPUT_DIR}/SMN_TET_wARG

vcftools --gzvcf ${VCF_sus} \
    --window-pi ${window_size} \
    --out ${OUTPUT_DIR}/susceptible
