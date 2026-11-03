#!/bin/bash
#SBATCH --time=0:15:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=convert_haploid_to_diploid
#SBATCH --output=/data/users/aikiror/AMR/Code/step6_ST10_eval/logFiles/2a_convert_haploid_to_diploid/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step6_ST10_eval/logFiles/2a_convert_haploid_to_diploid/error_%J.e
#SBATCH --partition=pibu_el8

#this script converts a haploid VCF to a diploid VCF by changing the genotype fields from {0, 1, .} to {0/0, 1/1, ./.}
#it also bgzips and indexes the resulting diploid VCF file


#/data/users/aikiror/AMR/Code/step6_ST10_eval/2a_convert_haploid_to_diploid.sh
#change --output, --error up above;
#change workdir, output_dir, VCF down below

set -euo pipefail

#DIRs
WORKDIR="/data/users/aikiror/AMR/Code/step6_ST10_eval"
OUTPUT_DIR="${WORKDIR}/output/2a_convert_haploid_to_diploid"
OUTPUT_1527_as_ref="${OUTPUT_DIR}/1527_as_ref"
OUTPUT_1529_as_ref="${OUTPUT_DIR}/1529_as_ref"

#ensure output dirs exist
mkdir -p ${OUTPUT_DIR} ${OUTPUT_1527_as_ref} ${OUTPUT_1529_as_ref}

#VCF file
VCF_w_1527_as_ref="${WORKDIR}/output/1a_snippy_multi_run_on_ST10/gbk_1527_as_ref/core.vcf"
VCF_w_1529_as_ref="${WORKDIR}/output/1a_snippy_multi_run_on_ST10/gbk_1529_as_ref/core.vcf"

#diploid VCF output files names and paths
DIPLOID_VCF_w_1527_as_ref="${OUTPUT_1527_as_ref}/ST10_core_diploid_w_1527_as_ref.vcf.gz"
DIPLOID_VCF_w_1529_as_ref="${OUTPUT_1529_as_ref}/ST10_core_diploid_w_1529_as_ref.vcf.gz"


#convert to diploid VCF files



#load bcftools module
module load BCFtools/1.12-GCC-10.3.0

#load and view vcf; modify from haploid to homozygous diploid; may not maintain HWE

# Convert haploid to homozygous diploid
#separate and save the header text untouched

#1527 as reference
bcftools view -h ${VCF_w_1527_as_ref} > ${OUTPUT_1527_as_ref}/vcf_header_1527.txt

#1529 as reference
bcftools view -h ${VCF_w_1529_as_ref} > ${OUTPUT_1529_as_ref}/vcf_header_1529.txt

####1527 as reference
#0 -> 0/0
#1 -> 1/1
#. -> ./. #missing
#they become homozygous diploid for whatever allele they've got
bcftools view ${VCF_w_1527_as_ref} | grep -v "^#" | \
    awk 'BEGIN{OFS="\t"} {
        for(i=10; i<=NF; i++) {
            if($i=="0") $i="0/0"
            else if($i=="1") $i="1/1"
            else if($i==".") $i="./."
        }
        print
    }' | cat ${OUTPUT_1527_as_ref}/vcf_header_1527.txt - | \
    bgzip > ${DIPLOID_VCF_w_1527_as_ref}

#index vcf -> generate .tbi
tabix ${DIPLOID_VCF_w_1527_as_ref}

#unzip so that one can also have the unzipped vcf file for downstream analysis if needed
gunzip -k ${DIPLOID_VCF_w_1527_as_ref}

####1529 as reference
#0 -> 0/0
#1 -> 1/1
#. -> ./. #missing
#they become homozygous diploid for whatever allele they've got
bcftools view ${VCF_w_1529_as_ref} | grep -v "^#" | \
    awk 'BEGIN{OFS="\t"} {
        for(i=10; i<=NF; i++) {
            if($i=="0") $i="0/0"
            else if($i=="1") $i="1/1"
            else if($i==".") $i="./."
        }
        print
    }' | cat ${OUTPUT_1529_as_ref}/vcf_header_1529.txt - | \
    bgzip > ${DIPLOID_VCF_w_1529_as_ref}

#index vcf -> generate .tbi
tabix ${DIPLOID_VCF_w_1529_as_ref}

#unzip so that one can also have the unzipped vcf file for downstream analysis if needed
gunzip -k ${DIPLOID_VCF_w_1529_as_ref}