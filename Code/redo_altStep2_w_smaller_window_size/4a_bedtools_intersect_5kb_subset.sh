#!/bin/bash
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --time=0:30:00
#SBATCH --job-name=bedtools_intersect
#SBATCH --output=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/4a_bedtools_intersect_5kb_subset/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/4a_bedtools_intersect_5kb_subset/error_%J.e
#SBATCH --partition=pibu_el8

#Code/redo_altStep2_w_smaller_window_size/4a_bedtools_intersect_5kb_subset

WORKDIR="/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size"
OUTPUT_DIR="${WORKDIR}/output/4a_bedtools_intersect_5kb_subset"
CLEAN_GFF_FILE="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/4a_generate_clean_gff_1527/1527_clean.gff"
CARD_BED="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/4c_compare_card_and_candidate_regions/abricate_card_results_1527.bed"

#location of bed files containing candidate windows
CANDIDATE_WINDOWS_FOLDER="/data/users/aikiror/AMR/step3_zoom_5kb_in_20kb/95thperc_Fst_5thperc_pi_passing_5kb/beds_0based"

#make output directory if it doesn't exist
mkdir -p $OUTPUT_DIR

comparisons=(
    "AMP_CHL_SMN_vs_susceptible"
    "SMN_TET_no_ARG_vs_AMP_CHL_SMN"
    "SMN_TET_no_ARG_vs_SMN_TET_wARG"
    "SMN_TET_no_ARG_vs_susceptible"
    "SMN_TET_wARG_vs_AMP_CHL_SMN"
    "SMN_TET_wARG_vs_susceptible"
)

#load bedtools module
module load BEDTools/2.30.0-GCC-10.3.0

for comp in "${comparisons[@]}"; do
  matches=( "${CANDIDATE_WINDOWS_FOLDER}/5kb_passing_in_20kb_candidates_${comp}"*.bed )

  # no match → bash leaves the pattern itself in matches[0]
  if [ ! -s "${matches[0]}" ]; then
    echo "${comp}: no candidate windows, skipping"
    continue
  fi

  BED_FILE="${matches[0]}"

  bedtools intersect -a "$BED_FILE" -b "$CLEAN_GFF_FILE" -wa -wb \
    > "${OUTPUT_DIR}/candidate_${comp}_gff_hits.tsv"

  bedtools intersect -a "$BED_FILE" -b "$CARD_BED" -wa -wb \
    > "${OUTPUT_DIR}/candidate_${comp}_card_hits.tsv"

  echo "${comp}: done"
done