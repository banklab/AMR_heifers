#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=32gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/3a_separate_vcf_by_pop/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/3a_separate_vcf_by_pop/error_%J.e
#SBATCH --partition=pibu_el8

#change --output, --error up above;
#change workdir, output_dir, VCF down below
#set up .pop files for each population, if applicable, in the ${POP_FOLDER_strains_gene_sus} folder; each .pop file should contain one sample name per line, corresponding to the samples in the VCF file

#3a_separate_vcf_by_pop

set -euo pipefail

WORKDIR="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"
OUTPUT_DIR="${WORKDIR}/output/3a_separate_vcf_by_pop"

mkdir -p $OUTPUT_DIR

#bgzipped VCF file
DIPLOID_VCF="${WORKDIR}/output/1a_convert_haploid_to_diploid/converted_to_diploid_vcf"

#sample list per group
POP_FOLDER_strains_gene_sus="/data/users/aikiror/AMR/Code/step2/metadata_VCF_list/strains_gene_sus_list"

#each is just a text file with one sample name per line, corresponding to the samples in the VCF file; e.g. AMP_CHL_SMN.pop: 1026\n 1336
POP_FILE_SMN_TET_no_ARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_no_ARG.pop"
POP_FILE_SMN_TET_wARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_wARG.pop"
POP_FILE_sus="${POP_FOLDER_strains_gene_sus}/susceptible.pop"
#load vcftools module
module load BCFtools/1.12-GCC-10.3.0

#filter the diploid VCF file to include only the samples in each population and save as separate VCF files
bcftools view -S ${POP_FILE_AMP_CHL_SMN} ${DIPLOID_VCF} -O z -o ${OUTPUT_DIR}/converted_to_diploid_filtered_for_AMP_CHL_SMN.vcf.gz
bcftools view -S ${POP_FILE_SMN_TET_no_ARG} ${DIPLOID_VCF} -O z -o ${OUTPUT_DIR}/converted_to_diploid_filtered_for_SMN_TET_no_ARG.vcf.gz
bcftools view -S ${POP_FILE_SMN_TET_wARG} ${DIPLOID_VCF} -O z -o ${OUTPUT_DIR}/converted_to_diploid_filtered_for_SMN_TET_wARG.vcf.gz
bcftools view -S ${POP_FILE_sus} ${DIPLOID_VCF} -O z -o ${OUTPUT_DIR}/converted_to_diploid_filtered_for_susceptible.vcf.gz

#index the filtered VCF files; generate .tbi index files for each filtered VCF file
bcftools index -t ${OUTPUT_DIR}/converted_to_diploid_filtered_for_AMP_CHL_SMN.vcf.gz
bcftools index -t ${OUTPUT_DIR}/converted_to_diploid_filtered_for_SMN_TET_no_ARG.vcf.gz
bcftools index -t ${OUTPUT_DIR}/converted_to_diploid_filtered_for_SMN_TET_wARG.vcf.gz
bcftools index -t ${OUTPUT_DIR}/converted_to_diploid_filtered_for_susceptible.vcf.gz

