#!/bin/bash
#SBATCH --time=10:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=file_creation
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/2_run_collate_and_filterR/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/2_run_collate_and_filterR/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


WORKDIR="/data/users/aikiror/AMR/Code"
STEP_1_OUTPUT="${WORKDIR}/step1.5_scoary2_output_processing/output/1_extract_per_gene"
OUTPUT_DIR="${WORKDIR}/step1.5_scoary2_output_processing/output/2_run_collate_and_filterR"

METADATA="${WORKDIR}/step1.5_scoary2_output_processing/output/0_prepare_metadata/isolate_metadata.tsv"

RSCRIPT="${WORKDIR}/step1.5_scoary2_output_processing/2_collate_and_filter.R"

#mkdir -p $OUTPUT_DIR - made in R script
#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a

Rscript ${RSCRIPT} \
    --per-gene-dir  ${STEP_1_OUTPUT} \
    --metadata      ${METADATA} \
    --outdir        ${OUTPUT_DIR}