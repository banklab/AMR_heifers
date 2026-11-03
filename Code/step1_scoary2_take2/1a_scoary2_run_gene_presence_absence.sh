#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=32G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=scoary2_analysis
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1_scoary2_take2/logFiles/1a_scoary2_run_gene_presence_absence/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1_scoary2_take2/logFiles/1a_scoary2_run_gene_presence_absence/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

set -euo pipefail
#pairwise = False; farmB included
#/data/users/aikiror/AMR/Code/step1_scoary2_take2/1a_scoary2_run_gene_presence_absence.sh
#path to container
CONTAINER="/data/users/aikiror/AMR/Code/tools/scoary-2_latest.sif"

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1_scoary2_take2/output/1a_scoary2_run_gene_presence_absence"
mkdir -p ${OUTPUTDIR}


#resistance traits
RESISTANCE_DIR="${OUTPUTDIR}/traits_resistance"
RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_resistance.csv"

#multidrug reistance
MULTIDRUG_DIR="${OUTPUTDIR}/multidrug_resistance"
MULTIDRUG_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_multidrug_resistance.csv"

#more than 1 drug
MORE_THAN_1_DRUG_DIR="${OUTPUTDIR}/more_than_1_drug_resistance"
MORE_THAN_1_DRUG_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_more_than_1drug_resistance.csv"

#individual antibiotic resistance 
INDIVIDUAL_ANTIBIOTIC_DIR="${OUTPUTDIR}/individual_antibiotic_resistance"
INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_individual_antibiotics.csv"

#methylation
METHYLATION_DIR="${OUTPUTDIR}/methylated_vs_unmethylated_trait"
METHYLATION_TRAITS="${WORKDIR}/Code/step1/output/5_run_methyl_scoary2_prep/methylation_traits.csv"

#antibiotic class
ANTIBIOTIC_CLASS_DIR="${OUTPUTDIR}/traits_antibiotic_class"
ANTIBIOTIC_CLASS_TRAITS="${WORKDIR}/Code/step1/output/6_run_antibiotic_class_scoary2_prep/traits_by_class_binary.csv"
ANTIBIOTIC_CLASS_TRAIT_INFO="${WORKDIR}/Code/step1/output/6_run_antibiotic_class_scoary2_prep/trait_info_classes.tsv"

#gene presence absence matrix, with 0/1 for absence/presence of genes in each isolate
GENE_PRESENCE_ABSENCE="/data/users/aikiror/AMR/Code/step1_scoary2_take2/output/0_explore_gene_presence_absence/gene_presence_absence_binary.csv"
#GENE_COUNT="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_count.tsv"
GENE_INFO="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_info.tsv"
CORE_TREE="${WORKDIR}/Code/files/core_tree.newick"

#resistance=1, susceptible=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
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
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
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
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
    --gene-info ${GENE_INFO} \
    --traits ${MORE_THAN_1_DRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MORE_THAN_1_DRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000 

#individual resistance = 1, not =0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
    --gene-info ${GENE_INFO} \
    --traits ${INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${INDIVIDUAL_ANTIBIOTIC_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000 

#methylation=1, unmethylated=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
    --gene-info ${GENE_INFO} \
    --traits ${METHYLATION_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${METHYLATION_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000 

#antibiotic class
#resistance=1, susceptible=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
    --gene-info ${GENE_INFO} \
    --traits ${ANTIBIOTIC_CLASS_TRAITS} \
    --trait-data-type 'binary:,' \
    --trait_info ${ANTIBIOTIC_CLASS_TRAIT_INFO} \
    --outdir ${ANTIBIOTIC_CLASS_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000 
