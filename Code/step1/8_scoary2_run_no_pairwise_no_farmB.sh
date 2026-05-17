#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=64G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=scoary2_farmA
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/8_scoary2_run_no_pairwise_no_farmB/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/8_scoary2_run_no_pairwise_no_farmB/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#pairwise = False; farmB removed
#8_scoary2_run_no_pairwise_no_farmB
#path to container
CONTAINER="/data/users/aikiror/AMR/Code/tools/scoary-2_latest.sif"

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/8_scoary2_run_no_pairwise_no_farmB"
mkdir -p ${OUTPUTDIR}

#gene count info
#no farmB
GENE_COUNT="/data/users/aikiror/AMR/Code/step1/output/7_filter_out_AMP_CHL_SMN(farmB)_prep_files/merged_gene_count.tsv"
GENE_INFO="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_info.tsv"
CORE_TREE="${WORKDIR}/Code/files/core_tree.newick"

#traits 
#no farmB
#methylation traits
METHYLATION_TRAITS="${WORKDIR}/Code/step1/output/7_filter_out_AMP_CHL_SMN(farmB)_prep_files/methylation_traits.csv"
METHYLATION_DIR="${OUTPUTDIR}/methylated_vs_unmethylated_trait"

#resistance traits
RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/7_filter_out_AMP_CHL_SMN(farmB)_prep_files/traits_resistance.csv"
RESISTANCE_DIR="${OUTPUTDIR}/traits_resistance"

#multidrug resistance (3+) traits
MULTIDRUG_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/7_filter_out_AMP_CHL_SMN(farmB)_prep_files/traits_multidrug_resistance.csv"
MULTIDRUG_DIR="${OUTPUTDIR}/multidrug_resistance"

#more than 1 drug resistance traits
MORE_THAN_1_DRUG_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/7_filter_out_AMP_CHL_SMN(farmB)_prep_files/traits_more_than_1drug_resistance.csv"
MORE_THAN_1_DRUG_DIR="${OUTPUTDIR}/more_than_1_drug_resistance"

#individual antibiotic resistance traits
INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/7_filter_out_AMP_CHL_SMN(farmB)_prep_files/traits_individual_antibiotics.csv"
INDIVIDUAL_ANTIBIOTIC_DIR="${OUTPUTDIR}/individual_antibiotic_resistance"

#antibiotic class traits
ANTIBIOTIC_CLASS_DIR="${OUTPUTDIR}/traits_antibiotic_class"
ANTIBIOTIC_CLASS_TRAITS="${WORKDIR}/Code/step1/output/7_filter_out_AMP_CHL_SMN(farmB)_prep_files/traits_by_antibiotic_class_binary.csv"
ANTIBIOTIC_CLASS_TRAIT_INFO="${WORKDIR}/Code/step1/output/6_run_antibiotic_class_scoary2_prep/trait_info_classes.tsv"

#methylation=1, unmethylated=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${METHYLATION_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${METHYLATION_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000 \
    --pairwise False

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
    --n_permut 1000 \
    --pairwise False

#mdr=1, not=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${MULTIDRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MULTIDRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000 \
    --pairwise False

#more_than_1_drug_resistance=1, 1_drug=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${MORE_THAN_1_DRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MORE_THAN_1_DRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000 \
    --pairwise False

#individual resistance = 1, not =0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${INDIVIDUAL_ANTIBIOTIC_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000 \
    --pairwise False

#antibiotic class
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
    --n_permut 1000 \
    --pairwise False