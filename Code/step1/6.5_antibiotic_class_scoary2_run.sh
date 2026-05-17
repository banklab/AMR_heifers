#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=64G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=scoary2_analysis
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/6.5_antibiotic_class_scoary2_run/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/6.5_antibiotic_class_scoary2_run/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#6.5_antibiotic_class_scoary2_run
#path to container
CONTAINER="/data/users/aikiror/AMR/Code/tools/scoary-2_latest.sif"

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/6.5_antibiotic_class_scoary2_run"
mkdir -p ${OUTPUTDIR}

ANTIBIOTIC_CLASS_DIR="${OUTPUTDIR}/traits_antibiotic_class"
ANTIBIOTIC_CLASS_TRAITS="${WORKDIR}/Code/step1/output/6_run_antibiotic_class_scoary2_prep/traits_by_class_binary.csv"
ANTIBIOTIC_CLASS_TRAIT_INFO="${WORKDIR}/Code/step1/output/6_run_antibiotic_class_scoary2_prep/trait_info_classes.tsv"

GENE_PRESENCE_ABSENCE="${WORKDIR}/Code/files/gene_presence_absence.csv"
GENE_COUNT="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_count.tsv"
GENE_INFO="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_info.tsv"
CORE_TREE="${WORKDIR}/Code/files/core_tree.newick"

#resistance=1, susceptible=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${ANTIBIOTIC_CLASS_TRAITS} \
    --trait-data-type 'binary:,' \
    --trait_info ${ANTIBIOTIC_CLASS_TRAIT_INFO} \
    --outdir ${ANTIBIOTIC_CLASS_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000
