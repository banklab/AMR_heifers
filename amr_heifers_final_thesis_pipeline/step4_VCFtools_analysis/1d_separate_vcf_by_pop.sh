#!/bin/bash
#SBATCH --time=0:15:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=2
#SBATCH --job-name=sep_vcf_by_pop
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1d_separate_vcf_by_pop/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1d_separate_vcf_by_pop/error_%J.e
#SBATCH --partition=pibu_el8

#this script separates a diploid VCF file into separate VCF files for each population based on the sample lists provided in the .pop files
#set up .pop files for each population, if applicable, in the ${POP_FOLDER_strains_gene_sus} folder; each .pop file should contain one sample name per line, corresponding to the samples in the VCF file
set -euo pipefail

#directories
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/1d_separate_vcf_by_pop"
mkdir -p "${OUTPUTDIR}"

#diploid vcf file generated in 1a_convert_haploid_to_diploid.sh
DIPLOID_VCF="${WORKDIR}/output/1a_convert_haploid_to_diploid/converted_to_diploid.vcf.gz"

#sample list per group
POP_FOLDER_strains_gene_sus="${WORKDIR}/metadata_VCF_list/strains_gene_sus_list"

#each is just a text file with one sample name per line, corresponding to the samples in the VCF file; e.g. AMP_CHL_SMN.pop: 1026\n 1336
POP_FILE_SMN_TET_no_ARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_no_ARG.pop"
POP_FILE_SMN_TET_wARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_wARG.pop"
POP_FILE_sus="${POP_FOLDER_strains_gene_sus}/susceptible.pop"
POP_FILE_AMP_CHL_SMN="${POP_FOLDER_strains_gene_sus}/AMP_CHL_SMN.pop"

#load vcftools module
module load BCFtools/1.12-GCC-10.3.0

#filter the diploid VCF file to include only the samples in each population and save as separate VCF files
bcftools view -S ${POP_FILE_AMP_CHL_SMN} ${DIPLOID_VCF} -O z -o ${OUTPUTDIR}/converted_to_diploid_filtered_for_AMP_CHL_SMN.vcf.gz
bcftools view -S ${POP_FILE_SMN_TET_no_ARG} ${DIPLOID_VCF} -O z -o ${OUTPUTDIR}/converted_to_diploid_filtered_for_SMN_TET_no_ARG.vcf.gz
bcftools view -S ${POP_FILE_SMN_TET_wARG} ${DIPLOID_VCF} -O z -o ${OUTPUTDIR}/converted_to_diploid_filtered_for_SMN_TET_wARG.vcf.gz
bcftools view -S ${POP_FILE_sus} ${DIPLOID_VCF} -O z -o ${OUTPUTDIR}/converted_to_diploid_filtered_for_susceptible.vcf.gz

#index the filtered VCF files; generate .tbi index files for each filtered VCF file
bcftools index -t ${OUTPUTDIR}/converted_to_diploid_filtered_for_AMP_CHL_SMN.vcf.gz
bcftools index -t ${OUTPUTDIR}/converted_to_diploid_filtered_for_SMN_TET_no_ARG.vcf.gz
bcftools index -t ${OUTPUTDIR}/converted_to_diploid_filtered_for_SMN_TET_wARG.vcf.gz
bcftools index -t ${OUTPUTDIR}/converted_to_diploid_filtered_for_susceptible.vcf.gz

