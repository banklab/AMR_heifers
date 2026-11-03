#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=bgzip_and_tabix
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/5a_sort_and_tabix_gff/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/5a_sort_and_tabix_gff/error_%J.e

#5a_sort_and_tabix_gff
#sorts and indexes a gff file
#create dirs
WORKDIR="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"
OUTPUTDIR="${WORKDIR}/output/5a_sort_and_tabix_gff"
mkdir -p ${OUTPUTDIR}
cd ${OUTPUTDIR}

#1527 gff - cleaned of trailing fasta info at end
GFF_FILE="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/4a_generate_clean_gff_1527/1527_clean.gff"
OUTPUT_GFF_FILE="${OUTPUTDIR}/1527_clean_sorted.gff.gz"

module load HTSlib/1.12-GCC-10.3.0

#keep lines that don't start with #, sort by first column (chromosome) and then by fourth column (start position), then compress to bgzip format
grep -v "^#" ${GFF_FILE} | sort -k1,1 -k4,4n | bgzip > ${OUTPUT_GFF_FILE}

#then index
tabix -p gff ${OUTPUT_GFF_FILE}