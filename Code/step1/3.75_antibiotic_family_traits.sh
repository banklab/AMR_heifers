#!/bin/bash
#SBATCH --array=1-19
#SBATCH --time=2:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=filter_file
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/3.75_antibiotic_family_traits/output_%A_%a.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/3.75_antibiotic_family_traits/error_%A_%a.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#3.75_antibiotic_family_traits

#dir
WORKDIR="/data/users/aikiror/AMR"
CARD_FILES="${WORKDIR}/Code/files/annot_of_all_genes_per_heifer_using_Bakta_from_abricate"
OUTPUTDIR="${WORKDIR}/Code/step1/output/3.75_antibiotic_family_traits"
CARD_LIST="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/card_files_list.txt"
mkdir -p "${OUTPUTDIR}"
mkdir -p "${OUTPUTDIR}/per_isolate"

#card.tsv file path for this array task
ISOLATE_PATH=`awk -v line=$SLURM_ARRAY_TASK_ID 'NR==line{print $0; exit}' ${CARD_LIST}`

#get isolate name by stripping path and suffix
ISOLATE=`basename ${ISOLATE_PATH} _card.tsv`

echo "Processing isolate: ${ISOLATE}"

#generate per-isolate traits file
#extracts unique resistance classes (col15) present in this isolate
#outputs isolate name and presence (1) for each resistance class found
#duplicates removed because we only need presence/absence per class
awk -F'\t' 'NR>1 {print $15}' ${ISOLATE_PATH} | sort -u > ${OUTPUTDIR}/per_isolate/${ISOLATE}_resistance_classes.txt

echo "Written: ${ISOLATE}_resistance_classes.txt"