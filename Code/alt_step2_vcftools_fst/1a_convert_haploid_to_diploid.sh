#!/bin/bash
#SBATCH --time=4:00:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=convert_haploid_to_diploid
#SBATCH --output=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/1a_convert_haploid_to_diploid/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/1a_convert_haploid_to_diploid/error_%J.e
#SBATCH --partition=pibu_el8


#change --output, --error up above;
#change workdir, output_dir, VCF down below

WORKDIR="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"
OUTPUT_DIR="${WORKDIR}/output/1a_convert_haploid_to_diploid"

mkdir -p $OUTPUT_DIR

#bgzipped VCF file
VCF="/data/users/aikiror/AMR/Code/step2/files/core_w_length_bgzip.vcf.gz"
DIPLOID_VCF="${OUTPUT_DIR}/converted_to_diploid_vcf"
#load bcftools module
module load BCFtools/1.12-GCC-10.3.0

#load and view vcf; modify from haploid to homozygous diploid; may not maintain HWE

# Convert haploid to homozygous diploid
#separate and save the header text untouched
bcftools view -h ${VCF} > ${OUTPUT_DIR}/vcf_header.txt

#0 -> 0/0
#1 -> 1/1
#. -> ./. #missing
#they become homozygous diploid for whatever allele they've got
bcftools view ${VCF} | grep -v "^#" | \
    awk 'BEGIN{OFS="\t"} {
        for(i=10; i<=NF; i++) {
            if($i=="0") $i="0/0"
            else if($i=="1") $i="1/1"
            else if($i==".") $i="./."
        }
        print
    }' | cat ${OUTPUT_DIR}/vcf_header.txt - | \
    bgzip > ${DIPLOID_VCF}

#index vcf -> generate .tbi
tabix ${DIPLOID_VCF}