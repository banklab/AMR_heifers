#!/bin/bash
#SBATCH --time=0:15:00
#SBATCH --mem=16gb
#SBATCH --cpus-per-task=8
#SBATCH --job-name=fst
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/2a_calc_fst/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/2a_calc_fst/error_%J.e
#SBATCH --partition=pibu_el8

#calculating fst with window size of 20000bp and no overlap between windows; and 5000 and no overlap
set -euo pipefail

#select a window size based off of snp_density results from 1b_snp_density.sh. The window size should be large enough to capture a sufficient number of SNPs per window, but not so large that it masks the signal of selection.
window_size=20000
#window size to facilitate exploration of larger window
smaller_window_size=5000

#directories
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/2a_calc_fst/${window_size}bp"
SMALLER_OUTPUTDIR="${WORKDIR}/output/2a_calc_fst/${smaller_window_size}bp"
mkdir -p "${OUTPUTDIR}" "${SMALLER_OUTPUTDIR}"

#pseudodiploid vcf file
VCF_FILE="${WORKDIR}/output/1a_convert_haploid_to_diploid/converted_to_diploid.vcf.gz"

#pop files for the different comparisons - based on resistance phenotype
POP_FOLDER_strains_gene_sus="${WORKDIR}/metadata_VCF_list/strains_gene_sus_list"

POP_FILE_AMP_CHL_SMN="${POP_FOLDER_strains_gene_sus}/AMP_CHL_SMN.pop"
POP_FILE_SMN_TET_no_ARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_no_ARG.pop"
POP_FILE_SMN_TET_wARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_wARG.pop"
POP_FILE_sus="${POP_FOLDER_strains_gene_sus}/susceptible.pop"

#load vcftools module
module load VCFtools/0.1.16-GCC-10.3.0 

#20KB windows
#fst calculations for the 6 different comparisons
#SMN-TET comparison noARG vs wARG
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --fst-window-size ${window_size} \
    --out ${OUTPUTDIR}/SMN_TETnoARG_vs_SMNTETwARG

#SMN-TET noARG vs sus
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --out ${OUTPUTDIR}/SMN_TETnoARG_vs_sus

#SMN-TET noARG vs AMP-CHL-SMN
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --fst-window-size ${window_size} \
    --out ${OUTPUTDIR}/SMN_TETnoARG_vs_AMP_CHL_SMN

#SMN-TET wARG vs AMP-CHL-SMN
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --fst-window-size ${window_size} \
    --out ${OUTPUTDIR}/SMN_TETwARG_vs_AMP_CHL_SMN

#AMP-SMN-CHL vs sus
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --out ${OUTPUTDIR}/AMP_CHL_SMN_vs_sus   

#SMN-TET wARG vs sus
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${window_size} \
    --out ${OUTPUTDIR}/SMN_TETwARG_vs_sus

#5KB WINDOWS
#fst calculations for the 6 different comparisons
#SMN-TET comparison noARG vs wARG
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --fst-window-size ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/SMN_TETnoARG_vs_SMNTETwARG

#SMN-TET noARG vs sus
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/SMN_TETnoARG_vs_sus

#SMN-TET noARG vs AMP-CHL-SMN
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --fst-window-size ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/SMN_TETnoARG_vs_AMP_CHL_SMN

#SMN-TET wARG vs AMP-CHL-SMN
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --fst-window-size ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/SMN_TETwARG_vs_AMP_CHL_SMN

#AMP-SMN-CHL vs sus
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/AMP_CHL_SMN_vs_sus   

#SMN-TET wARG vs sus
vcftools --gzvcf ${VCF_FILE} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --fst-window-size ${smaller_window_size} \
    --out ${SMALLER_OUTPUTDIR}/SMN_TETwARG_vs_sus