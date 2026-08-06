#!/bin/bash
#SBATCH --time=0:10:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=file_verification
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/2.5_run_verify_output/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/2.5_run_verify_output/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#Code/step1.5_scoary2_output_processing/2.5_run_verify_output.sh

WORKDIR="/data/users/aikiror/AMR/Code"
STEP_1_OUTPUT="${WORKDIR}/step1.5_scoary2_output_processing/output/1_extract_per_gene"
OUTPUT_DIR="${WORKDIR}/step1.5_scoary2_output_processing/output/2.5_run_verify_output"

METADATA="${WORKDIR}/step1.5_scoary2_output_processing/output/0_prepare_metadata/isolate_metadata.tsv"
MASTER_TSV="${WORKDIR}/step1.5_scoary2_output_processing/output/2_run_collate_and_filterR/master_long.tsv"
RSCRIPT="${WORKDIR}/step1.5_scoary2_output_processing/2.5_verify_output.R"

#mkdir -p $OUTPUT_DIR - made in R script
#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a

Rscript ${RSCRIPT} \
    --master    ${MASTER_TSV} \
    --metadata      ${METADATA} \
    --per-gene-dir  ${STEP_1_OUTPUT} \
