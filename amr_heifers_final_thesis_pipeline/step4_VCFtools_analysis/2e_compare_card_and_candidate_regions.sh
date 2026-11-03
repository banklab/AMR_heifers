#!/bin/bash
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --time=0:30:00
#SBATCH --job-name=bedtools_intersect
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/2e_compare_card_and_candidate_regions/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/2e_compare_card_and_candidate_regions/error_%J.e
#SBATCH --partition=pibu_el8

#this script compares the candidate windows identified in step 2d_plot_fst_pi_tajD_R
#with the CARD results from Abricate to see if any ARGs fall within the candidate windows
set -euo pipefail

#directories and files
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/2e_compare_card_and_candidate_regions"
CLEAN_GFF_FILE="${WORKDIR}/output/1e_generate_clean_gff_1527/1527_clean.gff"

#make output directory before anything writes into it
mkdir -p "${OUTPUTDIR}"

#--- inputs ---
#per-comparison candidate window BEDs from 2d (one file per pairwise comparison)
CANDIDATE_WINDOWS_FOLDER="${WORKDIR}/output/2d_plot_fst_pi_tajD_R/candidate_windows_95thperc_Fst_5thperc_pi/bed_0based_candidate_windows"
#abricate CARD screen of the 1527 reference assembly (tab-separated, 1-based inclusive coords)
ABRICATE_CARD_RESULTS_1527="${PROJDIR}/files/annot_of_all_genes_per_heifer_using_Bakta_from_abricate/1527_card.tsv"

#--- derived files, all written into this step's output dir ---
#all comparisons' windows pooled into one sorted, de-duplicated BED
WINDOWS_BED="${OUTPUTDIR}/unique_candidate_windows.bed"
#abricate TSV re-emitted as a true 0-based BED
BED_ABRICATE_CARD_RESULTS_1527="${OUTPUTDIR}/abricate_card_results_1527.bed"
#final intersection
OUTPUT_FILE="${OUTPUTDIR}/ARGS_in_candidate_regions.txt"

#--- pool the candidate windows ---
#cat (not echo - echo would write the filenames, not their contents)
#sort -u collapses windows that recur across comparisons, so an ARG is reported once per region
cat "${CANDIDATE_WINDOWS_FOLDER}"/candidate_windows_*_coord_0based.bed \
  | sort -k1,1 -k2,2n -u \
  > "${WINDOWS_BED}"

[[ -s "${WINDOWS_BED}" ]] || { echo "No candidate windows found in ${CANDIDATE_WINDOWS_FOLDER}" >&2; exit 1; }

#load bedtools module
module load BEDTools/2.30.0-GCC-10.3.0


awk 'BEGIN{OFS="\t"} NR>1 {
    #coordinates passed through as-is: this abricate output is already 0-based,
    #verified against 1527_clean.gff (GFF is 1-based inclusive; abricate START sits one lower)
    seq=$2; start=$3; end=$4; strand=$5; gene=$6
    cov=$7; covmap=$8; gaps=$9; pctcov=$10; pctid=$11
    db=$12; acc=$13; product=$14

    resistance=""
    for(i=15; i<=NF; i++) {
        resistance = (resistance=="" ? $i : resistance" "$i)
    }

    print seq, start, end, strand, gene, cov, covmap, gaps, pctcov, pctid, db, acc, product, resistance
}' "${ABRICATE_CARD_RESULTS_1527}" \
  | sort -k1,1 -k2,2n \
  > "${BED_ABRICATE_CARD_RESULTS_1527}"

[[ -s "${BED_ABRICATE_CARD_RESULTS_1527}" ]] || echo "WARNING: no CARD hits in ${ABRICATE_CARD_RESULTS_1527}" >&2

#--- intersect ---
#-wa -wb prints the full window record and the full ARG record for every overlap
bedtools intersect \
    -a "${WINDOWS_BED}" \
    -b "${BED_ABRICATE_CARD_RESULTS_1527}" \
    -wa -wb > "${OUTPUT_FILE}"

echo "Candidate windows: $(wc -l < "${WINDOWS_BED}")"
echo "CARD hits in 1527: $(wc -l < "${BED_ABRICATE_CARD_RESULTS_1527}")"
echo "Overlaps found:    $(wc -l < "${OUTPUT_FILE}")"