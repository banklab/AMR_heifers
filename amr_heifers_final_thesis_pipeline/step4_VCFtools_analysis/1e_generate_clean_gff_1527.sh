#!/bin/bash
#SBATCH --time=0:20:00
#SBATCH --mem=4gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=clean_gff
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1e_generate_clean_gff_1527/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1e_generate_clean_gff_1527/error_%J.e
#SBATCH --partition=pibu_el8

#this script generates a clean gff file without the fasta info towards the end of the file. This is needed for bedtools intersect to work properly with the gff file.
set -euo pipefail

PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/1e_generate_clean_gff_1527"
#make output directory if it doesn't exist
mkdir -p "${OUTPUTDIR}"

GFF_FILE="${PROJDIR}/files/annotation_output_w_gff/annotation_output_1527/1527.gff"


#generate a clean gff file without the fasta info towards the end of the file. This is needed for bedtools intersect to work properly with the gff file.
#exit as soon as the fasta info is reached
awk '/^##FASTA/{exit} {print}' $GFF_FILE > ${OUTPUTDIR}/1527_clean.gff
