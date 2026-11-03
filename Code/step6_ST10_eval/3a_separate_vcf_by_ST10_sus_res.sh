#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=1
#SBATCH --job-name=piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/step6_ST10_eval/logFiles/3a_separate_vcf_by_ST10_sus_res/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step6_ST10_eval/logFiles/3a_separate_vcf_by_ST10_sus_res/error_%J.e
#SBATCH --partition=pibu_el8

#change --output, --error up above;
#change workdir, output_dir, VCF down below
#set up .pop files for each population, if applicable, in the ${POP_FOLDER_strains_gene_sus} folder; each .pop file should contain one sample name per line, corresponding to the samples in the VCF file

#/data/users/aikiror/AMR/Code/step6_ST10_eval/3a_separate_vcf_by_ST10_sus_res.sh

set -euo pipefail

WORKDIR="/data/users/aikiror/AMR/Code/step6_ST10_eval"
OUTPUT_DIR="${WORKDIR}/output/3a_separate_vcf_by_ST10_sus_res"
OUTPUT_1527_as_ref="${OUTPUT_DIR}/1527_as_ref"
OUTPUT_1529_as_ref="${OUTPUT_DIR}/1529_as_ref"

#ensure output dirs exist
mkdir -p ${OUTPUT_DIR} ${OUTPUT_1527_as_ref} ${OUTPUT_1529_as_ref}

#bgzipped VCF files
DIPLOID_VCF_1527_as_ref="${WORKDIR}/output/2a_convert_haploid_to_diploid/1527_as_ref/ST10_core_diploid_w_1527_as_ref.vcf.gz"
DIPLOID_VCF_1529_as_ref="${WORKDIR}/output/2a_convert_haploid_to_diploid/1529_as_ref/ST10_core_diploid_w_1529_as_ref.vcf.gz"

#sample list per group
POP_FOLDER_ST10_comp="/data/users/aikiror/AMR/Code/step2/metadata_VCF_list/ST10_comp"

#each is just a text file with one sample name per line, corresponding to the samples in the VCF file; e.g. AMP_CHL_SMN.pop: 1026\n 1336
POP_FILE_ST10_sus="${POP_FOLDER_ST10_comp}/ST10_sus.pop"
POP_FILE_ST10_res="${POP_FOLDER_ST10_comp}/ST10_res.pop"

#load vcftools module
module load BCFtools/1.12-GCC-10.3.0

#1527 as reference

#filter the diploid VCF file to include only the samples in each population and save as separate VCF files
bcftools view -S ${POP_FILE_ST10_sus} ${DIPLOID_VCF_1527_as_ref} -O z -o "${OUTPUT_1527_as_ref}/ST10_core_diploid_w_1527_as_ref_filtered_for_sus.vcf.gz"
bcftools view -S ${POP_FILE_ST10_res} ${DIPLOID_VCF_1527_as_ref} -O z -o "${OUTPUT_1527_as_ref}/ST10_core_diploid_w_1527_as_ref_filtered_for_res.vcf.gz"

#index the filtered VCF files; generate .tbi index files for each filtered VCF file
bcftools index -t ${OUTPUT_1527_as_ref}/ST10_core_diploid_w_1527_as_ref_filtered_for_sus.vcf.gz
bcftools index -t ${OUTPUT_1527_as_ref}/ST10_core_diploid_w_1527_as_ref_filtered_for_res.vcf.gz


#1529 as reference

#filter the diploid VCF file to include only the samples in each population and save as separate VCF files
bcftools view -S ${POP_FILE_ST10_sus} ${DIPLOID_VCF_1529_as_ref} -O z -o "${OUTPUT_1529_as_ref}/ST10_core_diploid_w_1529_as_ref_filtered_for_sus.vcf.gz"
bcftools view -S ${POP_FILE_ST10_res} ${DIPLOID_VCF_1529_as_ref} -O z -o "${OUTPUT_1529_as_ref}/ST10_core_diploid_w_1529_as_ref_filtered_for_res.vcf.gz"

#index the filtered VCF files; generate .tbi index files for each filtered VCF file
bcftools index -t ${OUTPUT_1529_as_ref}/ST10_core_diploid_w_1529_as_ref_filtered_for_sus.vcf.gz
bcftools index -t ${OUTPUT_1529_as_ref}/ST10_core_diploid_w_1529_as_ref_filtered_for_res.vcf.gz

#unzip so that reg vcf files also accessible
gunzip -k ${OUTPUT_1529_as_ref}/*.vcf.gz
gunzip -k ${OUTPUT_1527_as_ref}/*.vcf.gz