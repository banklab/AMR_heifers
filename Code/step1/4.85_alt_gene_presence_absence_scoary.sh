#!/bin/bash
#SBATCH --time=2:00:00
#SBATCH --mem=64G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=scoary2_analysis
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/4.85_individual_run_scoary2/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/4.85_individual_run_scoary2/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#uses gene_count.tsv instead of gene_matrix.txt, and gene_data_type 'gene-count:\t' instead of 'gene-list:,'
#uses the core_tree.newick file for phylogenetic correction
#also uses gene_info.tsv for scoary2 to get the gene names and descriptions

#FINAL
#4.85_individual_run_scoary2
#path to container
CONTAINER="/data/users/aikiror/AMR/Code/tools/scoary-2_latest.sif"

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/4.85_individual_run_scoary2"
mkdir -p ${OUTPUTDIR}

RESISTANCE_DIR="${OUTPUTDIR}/traits_resistance"
RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_resistance.csv"

MULTIDRUG_DIR="${OUTPUTDIR}/multidrug_resistance"
MULTIDRUG_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_multidrug_resistance.csv"

MORE_THAN_1_DRUG_DIR="${OUTPUTDIR}/more_than_1_drug_resistance"
MORE_THAN_1_DRUG_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_more_than_1drug_resistance.csv"

INDIVIDUAL_ANTIBIOTIC_DIR="${OUTPUTDIR}/individual_antibiotic_resistance"
INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_individual_antibiotics.csv"

GENE_COUNT="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_count.tsv"
GENE_INFO="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_info.tsv"
CORE_TREE="${WORKDIR}/Code/files/core_tree.newick"

#resistance=1, susceptible=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${RESISTANCE_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000


# #mdr=1, not=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${MULTIDRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MULTIDRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000


# #more_than_1_drug_resistance=1, 1_drug=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${MORE_THAN_1_DRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MORE_THAN_1_DRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000

# #individual resistance = 1, not =0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${INDIVIDUAL_ANTIBIOTIC_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000
