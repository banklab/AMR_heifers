#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=4gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=clean_gff
#SBATCH --output=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/4a_generate_clean_gff_1527/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/4a_generate_clean_gff_1527/error_%J.e
#SBATCH --partition=pibu_el8

WORKDIR="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"
OUTPUT_DIR="${WORKDIR}/output/4a_generate_clean_gff_1527"
GFF_FILE="/data/users/aikiror/AMR/Code/files/annota_output_w_gff/1527/annotation_output_1527/1527.gff"

#make output directory if it doesn't exist
mkdir -p $OUTPUT_DIR

#generate a clean gff file without the fasta info towards the end of the file. This is needed for bedtools intersect to work properly with the gff file.
#exit as soon as the fasta info is reached
awk '/^##FASTA/{exit} {print}' $GFF_FILE > ${OUTPUT_DIR}/1527_clean.gff
