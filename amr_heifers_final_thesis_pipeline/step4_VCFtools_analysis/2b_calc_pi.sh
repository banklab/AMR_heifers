#!/bin/bash
#SBATCH --time=0:15:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=2
#SBATCH --job-name=pi_calc
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/2b_calc_pi/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/2b_calc_pi/error_%J.e
#SBATCH --partition=pibu_el8

#this script calculates nucleotide diversity (pi) for each population using VCFtools, based on the diploid VCF file and the population-specific VCF files generated in 1d_separate_vcf_by_pop.sh. 
window_size=20000

#window size to facilitate exploration of larger window
smaller_window_size=5000

PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/2b_calc_pi/${window_size}bp"
SMALLER_OUTPUTDIR="${WORKDIR}/output/2b_calc_pi/${smaller_window_size}bp"

mkdir -p "${OUTPUTDIR}" "${SMALLER_OUTPUTDIR}"

#bgzipped VCF file 
DIPLOID_VCF="${WORKDIR}/output/1a_convert_haploid_to_diploid/converted_to_diploid.vcf.gz"

#vcfs by population generated in 1d_separate_vcf_by_pop.sh
VCFS_BY_POP_FOLDER="${WORKDIR}/output/1d_separate_vcf_by_pop"

VCF_AMP_CHL_SMN="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_AMP_CHL_SMN.vcf.gz"
VCF_SMN_TET_no_ARG="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_SMN_TET_no_ARG.vcf.gz"
VCF_SMN_TET_wARG="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_SMN_TET_wARG.vcf.gz"
VCF_sus="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_susceptible.vcf.gz"

#load vcftools module
module load VCFtools/0.1.16-GCC-10.3.0 

#pi calculations per population
vcftools --gzvcf ${VCF_AMP_CHL_SMN} \
    --window-pi ${window_size} \
    --out ${OUTPUTDIR}/AMP_CHL_SMN

vcftools --gzvcf ${VCF_SMN_TET_no_ARG} \
    --window-pi ${window_size} \
    --out ${OUTPUTDIR}/SMN_TET_no_ARG

vcftools --gzvcf ${VCF_SMN_TET_wARG} \
    --window-pi ${window_size} \
    --out ${OUTPUTDIR}/SMN_TET_wARG

vcftools --gzvcf ${VCF_sus} \
    --window-pi ${window_size} \
    --out ${OUTPUTDIR}/susceptible

#5KB
vcftools --gzvcf ${VCF_AMP_CHL_SMN} \
    --window-pi ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/AMP_CHL_SMN

vcftools --gzvcf ${VCF_SMN_TET_no_ARG} \
    --window-pi ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/SMN_TET_no_ARG

vcftools --gzvcf ${VCF_SMN_TET_wARG} \
    --window-pi ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/SMN_TET_wARG

vcftools --gzvcf ${VCF_sus} \
    --window-pi ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/susceptible