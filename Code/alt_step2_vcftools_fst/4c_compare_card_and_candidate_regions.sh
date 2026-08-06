#!/bin/bash
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --time=0:30:00
#SBATCH --job-name=bedtools_intersect
#SBATCH --output=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/4c_compare_card_and_candidate_regions/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/4c_compare_card_and_candidate_regions/error_%J.e
#SBATCH --partition=pibu_el8

WORKDIR="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"
OUTPUT_DIR="${WORKDIR}/output/4c_compare_card_and_candidate_regions"
CLEAN_GFF_FILE="${WORKDIR}/output/4a_generate_clean_gff_1527/1527_clean.gff"
WINDOWS_BED="/data/users/aikiror/AMR/candidate_windows.bed"
ABRICATE_CARD_RESULTS_1527="/data/users/aikiror/AMR/Code/files/annot_of_all_genes_per_heifer_using_Bakta_from_abricate/1527_card.tsv"
BED_ABRICATE_CARD_RESULTS_1527="${WORKDIR}/output/4c_compare_card_and_candidate_regions/abricate_card_results_1527.bed"

OUTPUT_FILE="${OUTPUT_DIR}/ARGS_in_candidate_regions.txt"

#make output directory if it doesn't exist
mkdir -p $OUTPUT_DIR

#load bedtools module
module load BEDTools/2.30.0-GCC-10.3.0

#convert the Abricate CARD results to a BED file format (chromosome, start, end, gene name)
#cut --complement -f1 ${ABRICATE_CARD_RESULTS_1527} | tr ' ' '\t' > ${BED_ABRICATE_CARD_RESULTS_1527}
# sed 's/\t$//' ${ABRICATE_CARD_RESULTS_1527} | \
#     cut --complement -f1 > ${BED_ABRICATE_CARD_RESULTS_1527}

# awk 'BEGIN{OFS="\t"} NR>1 {print $2, $3, $4, $6, $15}' \
#     ${ABRICATE_CARD_RESULTS_1527} > ${BED_ABRICATE_CARD_RESULTS_1527}

# awk 'BEGIN{OFS="\t"} NR>1 {
#     $1=""
#     sub(/^\t/, "")
#     print
# }' ${ABRICATE_CARD_RESULTS_1527} > ${BED_ABRICATE_CARD_RESULTS_1527}

awk 'BEGIN{OFS="\t"} NR>1 {
    # extract fixed columns
    seq=$2; start=$3; end=$4; strand=$5; gene=$6
    cov=$7; covmap=$8; gaps=$9; pctcov=$10; pctid=$11
    db=$12; acc=$13; product=$14
    
    # everything from col 15 onwards joined as one field
    resistance=""
    for(i=15; i<=NF; i++) {
        resistance = (resistance=="" ? $i : resistance" "$i)
    }
    
    print seq, start, end, strand, gene, cov, covmap, gaps, pctcov, pctid, db, acc, product, resistance
}' ${ABRICATE_CARD_RESULTS_1527} > ${BED_ABRICATE_CARD_RESULTS_1527}

# check if any ARGs fall in candidate windows
bedtools intersect \
    -a ${WINDOWS_BED} \
    -b ${BED_ABRICATE_CARD_RESULTS_1527} \
    -wa -wb > ${OUTPUT_FILE}