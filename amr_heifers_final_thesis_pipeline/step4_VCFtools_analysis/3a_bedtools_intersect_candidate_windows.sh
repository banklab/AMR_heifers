#!/bin/bash
#SBATCH --mem=4gb
#SBATCH --cpus-per-task=8
#SBATCH --time=0:15:00
#SBATCH --job-name=bedtools_intersect
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/3a_bedtools_intersect_candidate_windows/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/3a_bedtools_intersect_candidate_windows/error_%J.e
#SBATCH --partition=pibu_el8

#this script intersects each comparison's candidate windows against two annotation
#sets separately: the Bakta gene annotations (which genes sit in the window) and the
#abricate CARD hits (whether any ARG sits in the window). One pair of output files
#per comparison, so the comparison of origin is never lost.
set -euo pipefail

#directories
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/3a_bedtools_intersect_candidate_windows"
mkdir -p "${OUTPUTDIR}"

#gene annotations for the 1527 reference, with the trailing FASTA block stripped (from 1e)
CLEAN_GFF_FILE="${WORKDIR}/output/1e_generate_clean_gff_1527/1527_clean.gff"
#abricate CARD screen of 1527, re-emitted as BED (from 2e)
CARD_BED="${WORKDIR}/output/2e_compare_card_and_candidate_regions/abricate_card_results_1527.bed"

#location of bed files containing candidate windows (one per comparison, from 2d)
CANDIDATE_WINDOWS_FOLDER="${WORKDIR}/output/2d_plot_fst_pi_tajD_R/candidate_windows_95thperc_Fst_5thperc_pi/bed_0based_candidate_windows"

#the six pairwise group comparisons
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
  #glob rather than a fixed name, since the suffix after the comparison varies
  matches=( "${CANDIDATE_WINDOWS_FOLDER}/candidate_windows_${comp}"*.bed )

  # no match -> bash leaves the pattern itself in matches[0]
  # an empty file is also skipped: SMN_TET_wARG_vs_susceptible legitimately has
  # zero candidate windows, so this is an expected outcome, not a failure
  if [ ! -s "${matches[0]}" ]; then
    echo "${comp}: no candidate windows, skipping"
    continue
  fi

  BED_FILE="${matches[0]}"

  #which annotated genes overlap the candidate windows
  #-wa -wb prints the full window record and the full GFF record for each overlap
  bedtools intersect -a "$BED_FILE" -b "$CLEAN_GFF_FILE" -wa -wb \
    > "${OUTPUTDIR}/candidate_${comp}_gff_hits.tsv"

  #whether any CARD ARG overlaps the candidate windows
  bedtools intersect -a "$BED_FILE" -b "$CARD_BED" -wa -wb \
    > "${OUTPUTDIR}/candidate_${comp}_card_hits.tsv"

  echo "${comp}: $(wc -l < "${OUTPUTDIR}/candidate_${comp}_gff_hits.tsv") gene hits, $(wc -l < "${OUTPUTDIR}/candidate_${comp}_card_hits.tsv") CARD hits"
done