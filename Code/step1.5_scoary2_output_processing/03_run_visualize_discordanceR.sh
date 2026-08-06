#!/bin/bash
#SBATCH --time=0:10:00
#SBATCH --mem=32G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=visualization
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/03_run_visualize_discordanceR/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/03_run_visualize_discordanceR/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


WORKDIR="/data/users/aikiror/AMR/Code"
STEP_1_OUTPUT="${WORKDIR}/step1.5_scoary2_output_processing/output/1_extract_per_gene"
OUTPUT_DIR="${WORKDIR}/step1.5_scoary2_output_processing/output/03_run_visualize_discordanceR_4"

METADATA="${WORKDIR}/step1.5_scoary2_output_processing/output/0_prepare_metadata/isolate_metadata.tsv"
MASTER_TSV="${WORKDIR}/step1.5_scoary2_output_processing/output/2_run_collate_and_filterR/master_long.tsv"
RSCRIPT="${WORKDIR}/step1.5_scoary2_output_processing/03_visualize_discordance.R"

TREE="${WORKDIR}/files/core_tree.newick"
#mkdir -p $OUTPUT_DIR - made in R script
#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a

Rscript ${RSCRIPT} \
    --master    ${MASTER_TSV} \
    --tree     ${TREE} \
    --outdir        ${OUTPUT_DIR} \
    --metadata     ${METADATA}