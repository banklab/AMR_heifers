#!/bin/bash
#SBATCH --array=1-19
#SBATCH --time=2:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=filter_file
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/logFiles/1b_CARD_count_of_genes/output_%A_%a.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/logFiles/1b_CARD_count_of_genes/error_%A_%a.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

set -euo pipefail

PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step2_mGWAS_w_scoary2"
INPUTDIR="${PROJDIR}/input"

#3.5_generate_alt_gene_count_for_scoary2
amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/1b_CARD_count_of_genes.sh
/data/users/aikiror/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/1b_CARD_presence_absence.sh


#dir
WORKDIR="/data/users/${USER}/AMR"
CARD_FILES="${WORKDIR}/Code/files/annot_of_all_genes_per_heifer_using_Bakta_from_abricate"
OUTPUTDIR="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2"
CARD_LIST="${OUTPUTDIR}/card_files_list.txt"
mkdir -p "${OUTPUTDIR}"
mkdir -p "${OUTPUTDIR}/per_isolate"

#list of card files to iterate over
ls ${CARD_FILES}/*_card.tsv > ${CARD_LIST}

#card.tsv file path for this array task
ISOLATE_PATH=`awk -v line=$SLURM_ARRAY_TASK_ID 'NR==line{print $0; exit}' ${CARD_LIST}`

#get isolate name by stripping path and suffix ---
ISOLATE=`basename ${ISOLATE_PATH} _card.tsv`

echo "Processing isolate: ${ISOLATE}"

# --- generate gene_info for this isolate ---
# extracts gene name (col6), product (col14), resistance class (col15)
# skips header line, removes duplicates
echo -e "Gene\tProduct\tResistance" > ${OUTPUTDIR}/per_isolate/${ISOLATE}_gene_info.tsv
awk -F'\t' 'NR>1 {print $6 "\t" $14 "\t" $15}' ${ISOLATE_PATH} | sort -u >> ${OUTPUTDIR}/per_isolate/${ISOLATE}_gene_info.tsv

echo "Written: ${ISOLATE}_gene_info.tsv"

# --- generate gene_count for this isolate ---
# counts how many times each gene appears (one row per hit = one copy)
# outputs gene name and count as two columns
echo -e "Gene\t${ISOLATE}" > ${OUTPUTDIR}/per_isolate/${ISOLATE}_gene_count.tsv
awk -F'\t' 'NR>1 {print $6}' ${ISOLATE_PATH} | sort | uniq -c | awk '{print $2 "\t" $1}' >> ${OUTPUTDIR}/per_isolate/${ISOLATE}_gene_count.tsv

echo "Written: ${ISOLATE}_gene_count.tsv"




