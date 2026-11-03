#!/bin/bash
#SBATCH --time=0:20:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=4
#SBATCH --job-name=convert_haploid_to_diploid
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1a_convert_haploid_to_diploid/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1a_convert_haploid_to_diploid/error_%J.e
#SBATCH --partition=pibu_el8

#this script recodes the haploid genotype to the diploid genotype
set -euo pipefail

#directories
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/1a_convert_haploid_to_diploid"
mkdir -p "${OUTPUTDIR}"

#output from snippy-multi run, haploid vcf file
HAPLOID_VCF_BGZIPPED="${PROJDIR}/step3_variant_calling/output/2a_snippy_multi_run_genbank/core.vcf.gz"

#load module 
module load HTSlib/1.12-GCC-10.3.0

#index
tabix -f -p vcf ${HAPLOID_VCF_BGZIPPED}

#diploid file name
DIPLOID_VCF="${OUTPUTDIR}/converted_to_diploid.vcf.gz"

#load bcftools module
module load BCFtools/1.12-GCC-10.3.0

#load and view vcf; modify from haploid to homozygous diploid

#Convert haploid to homozygous diploid
#separate and save the header text untouched
bcftools view -h ${HAPLOID_VCF_BGZIPPED} > ${OUTPUTDIR}/vcf_header.txt

#0 -> 0/0
#1 -> 1/1
#. -> ./. #missing
#they become homozygous diploid for whatever allele they've got
bcftools view ${HAPLOID_VCF_BGZIPPED} | grep -v "^#" | \
    awk 'BEGIN{OFS="\t"} {
        for(i=10; i<=NF; i++) {
            if($i=="0") $i="0/0"
            else if($i=="1") $i="1/1"
            else if($i==".") $i="./."
        }
        print
    }' | cat ${OUTPUTDIR}/vcf_header.txt - | \
    bgzip > ${DIPLOID_VCF}

#index vcf -> generate .tbi
tabix -f -p vcf ${DIPLOID_VCF}

#sanity check: record counts must match
echo "haploid: $(bcftools view -H "${HAPLOID_VCF_BGZIPPED}" | wc -l)"
echo "diploid: $(bcftools view -H "${DIPLOID_VCF}" | wc -l)"