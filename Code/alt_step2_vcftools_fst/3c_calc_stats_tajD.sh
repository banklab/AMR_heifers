#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=32gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/3c_calc_stats_tajD/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/3c_calc_stats_tajD/error_%J.e
#SBATCH --partition=pibu_el8

#3c_calc_stats_tajD

set -euo pipefail

WORKDIR="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"
OUTPUT_DIR="${WORKDIR}/output/3c_calc_stats_tajD"

mkdir -p $OUTPUT_DIR

#bgzipped VCF file
DIPLOID_VCF="${WORKDIR}/output/1a_convert_haploid_to_diploid/converted_to_diploid_vcf"

#vcfs by population generated in 3a_separate_vcf_by_pop.sh
VCFS_BY_POP_FOLDER="${WORKDIR}/output/3a_separate_vcf_by_pop"

VCF_AMP_CHL_SMN="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_AMP_CHL_SMN.vcf.gz"
VCF_SMN_TET_no_ARG="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_SMN_TET_no_ARG.vcf.gz"
VCF_SMN_TET_wARG="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_SMN_TET_wARG.vcf.gz"
VCF_sus="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_susceptible.vcf.gz"

#load vcftools module
module load VCFtools/0.1.16-GCC-10.3.0 

window_size=30000
window_step=15000

#calc tajimas D for whole population
vcftools --gzvcf ${DIPLOID_VCF} \
    --TajimaD ${window_size} \
    --out ${OUTPUT_DIR}/tajimasD_stats

#calc tajimas D for each population
vcftools --gzvcf ${VCF_AMP_CHL_SMN} \
    --TajimaD ${window_size} \
    --out ${OUTPUT_DIR}/tajimasD_stats_AMP_CHL_SMN

vcftools --gzvcf ${VCF_SMN_TET_no_ARG} \
    --TajimaD ${window_size} \
    --out ${OUTPUT_DIR}/tajimasD_stats_SMN_TET_no_ARG       

vcftools --gzvcf ${VCF_SMN_TET_wARG} \
    --TajimaD ${window_size} \
    --out ${OUTPUT_DIR}/tajimasD_stats_SMN_TET_wARG

vcftools --gzvcf ${VCF_sus} \
    --TajimaD ${window_size} \
    --out ${OUTPUT_DIR}/tajimasD_stats_susceptible