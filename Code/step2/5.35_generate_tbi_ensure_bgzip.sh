#!/bin/bash
#SBATCH --time=0:20:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=4
#SBATCH --job-name=tbi_bgzip
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/5.35_generate_tbi_ensure_bgzip/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/5.35_generate_tbi_ensure_bgzip/error_%J.e
#SBATCH --partition=pibu_el8

#5.35_generate_tbi_ensure_bgzip.sh

#directories
WORKDIR="/data/users/aikiror/AMR/Code/step2"
OUTPUT_DIR="${WORKDIR}/output/5.35_generate_tbi_ensure_bgzip"
mkdir -p ${OUTPUT_DIR}

VCF_FILE="${WORKDIR}/files/core_w_length.vcf"
BGZIP_FILE_NAME="${WORKDIR}/files/core_w_length_bgzip.vcf.gz"
# VCF_FILE="/data/users/aikiror/AMR/Code/step2/output/5.15_alter_contig_names_bcftools/underscore_updates_sample_name_core_vcf.gz"
# BGZIP_FILE_NAME="/data/users/aikiror/AMR/Code/step2/output/5.15_alter_contig_names_bcftools/underscore_updates_sample_name_core_bgzip_vcf"

#load tool to generate .tbi files
module load BCFtools/1.12-GCC-10.3.0

#ensure its in bgzip format:
bcftools view -Oz -o ${BGZIP_FILE_NAME} ${VCF_FILE}
#gunzip -c ${VCF_FILE} | bgzip > ${BGZIP_FILE_NAME}

#generate .tbi
bcftools index -t ${BGZIP_FILE_NAME}