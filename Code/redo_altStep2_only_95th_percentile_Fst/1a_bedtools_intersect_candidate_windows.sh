#!/bin/bash
#SBATCH --mem=4gb
#SBATCH --cpus-per-task=8
#SBATCH --time=0:30:00
#SBATCH --job-name=bedtools_intersect
#SBATCH --output=/data/users/aikiror/AMR/Code/redo_altStep2_only_95th_percentile_Fst/logFiles/1a_bedtools_intersect_candidate_windows/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/redo_altStep2_only_95th_percentile_Fst/logFiles/1a_bedtools_intersect_candidate_windows/error_%J.e
#SBATCH --partition=pibu_el8

#/data/users/aikiror/AMR/Code/redo_altStep2_only_95th_percentile_Fst/1a_bedtools_intersect_candidate_windows.sh

#dirs 
WORKDIR="/data/users/aikiror/AMR/Code/redo_altStep2_only_95th_percentile_Fst"
OUTPUT_DIR="${WORKDIR}/output/1a_bedtools_intersect_candidate_windows"

CLEAN_GFF_FILE="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/4a_generate_clean_gff_1527/1527_clean.gff"
CARD_BED="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/4c_compare_card_and_candidate_regions/abricate_card_results_1527.bed"

#location of bed files containing candidate windows only; using the 20kb windows generated based off of the 95th percentile of Fst 
CANDIDATE_WINDOWS_FOLDER="/data/users/aikiror/AMR/candidate_windows/onlyFst95th"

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
  BED_FILE="${CANDIDATE_WINDOWS_FOLDER}/candidate_windows_95thFst${comp}.bed"

  # skip empty candidate sets
  if [ ! -s "$BED_FILE" ]; then
    echo "${comp}: no candidate windows, skipping"
    continue
  fi

  bedtools intersect -a "$BED_FILE" -b "$CLEAN_GFF_FILE" -wa -wb \
    > "${OUTPUT_DIR}/Fst95th_candidate_${comp}_gff_hits.tsv"

  bedtools intersect -a "$BED_FILE" -b "$CARD_BED" -wa -wb \
    > "${OUTPUT_DIR}/Fst95th_candidate_${comp}_card_hits.tsv"
done