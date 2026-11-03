#!/bin/bash
#SBATCH --time=0:45:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=scoary2_analysis
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1_scoary2_take2/logFiles/1b_scoary2_run_gene_presence_absence_SMN_TET/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1_scoary2_take2/logFiles/1b_scoary2_run_gene_presence_absence_SMN_TET/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

set -euo pipefail
#removed susceptible isolates 1341, 1527 , and AMP-CHL-SMN isolates 1026, 1336, from traits files
#/data/users/aikiror/AMR/Code/step1_scoary2_take2/1b_scoary2_run_gene_presence_absence_SMN_TET.sh
#path to container
CONTAINER="/data/users/aikiror/AMR/Code/tools/scoary-2_latest.sif"

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1_scoary2_take2/output/1b_scoary2_run_gene_presence_absence_SMN_TET_take2"
TRAIT_DIR="${WORKDIR}/Code/step1_scoary2_take2/output/0b_filter_out_isolates_rm_1026_1336_1341_1527"
mkdir -p ${OUTPUTDIR}


#resistance traits
RESISTANCE_DIR="${OUTPUTDIR}/traits_resistance"
RESISTANCE_TRAITS="${TRAIT_DIR}/traits_resistance.csv"

#multidrug reistance
MULTIDRUG_DIR="${OUTPUTDIR}/multidrug_resistance"
MULTIDRUG_RESISTANCE_TRAITS="${TRAIT_DIR}/traits_multidrug_resistance.csv"

#more than 1 drug
MORE_THAN_1_DRUG_DIR="${OUTPUTDIR}/more_than_1_drug_resistance"
MORE_THAN_1_DRUG_RESISTANCE_TRAITS="${TRAIT_DIR}/traits_more_than_1drug_resistance.csv"

#individual antibiotic resistance 
INDIVIDUAL_ANTIBIOTIC_DIR="${OUTPUTDIR}/individual_antibiotic_resistance"
INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS="${TRAIT_DIR}/traits_individual_antibiotics.csv"

#methylation
METHYLATION_DIR="${OUTPUTDIR}/methylated_vs_unmethylated_trait"
METHYLATION_TRAITS="${WORKDIR}/Code/step1/output/5_run_methyl_scoary2_prep/methylation_traits.csv"

#antibiotic class
ANTIBIOTIC_CLASS_DIR="${OUTPUTDIR}/traits_antibiotic_class"
ANTIBIOTIC_CLASS_TRAITS="${TRAIT_DIR}/traits_by_antibiotic_class_binary.csv"

MOTIF_METHYLATION_DIR="${OUTPUTDIR}/motif_methylation_trait"
MOTIF_METHYLATION_TRAITS="${TRAIT_DIR}/motif_methylation_traits.csv"

#gene presence absence matrix, with 0/1 for absence/presence of genes in each isolate
GENE_PRESENCE_ABSENCE="/data/users/aikiror/AMR/Code/step1_scoary2_take2/output/0b_filter_out_isolates_rm_1026_1336_1341_1527/gene_presence_absence_binary.csv"
#GENE_COUNT="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_count.tsv"
GENE_INFO="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_info.tsv"
#CORE_TREE="${WORKDIR}/Code/files/core_tree.newick"

#resistance=1, susceptible=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
    --gene-info ${GENE_INFO} \
    --traits ${RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${RESISTANCE_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --n_permut 1000


#mdr=1, not=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
    --gene-info ${GENE_INFO} \
    --traits ${MULTIDRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MULTIDRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --n_permut 1000


#more_than_1_drug_resistance=1, 1_drug=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
    --gene-info ${GENE_INFO} \
    --traits ${MORE_THAN_1_DRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MORE_THAN_1_DRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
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
    --n_permut 1000 

#antibiotic class
#resistance=1, susceptible=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:,' \
    --gene-info ${GENE_INFO} \
    --traits ${ANTIBIOTIC_CLASS_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${ANTIBIOTIC_CLASS_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --n_permut 1000 

#methylation=1, unmethylated=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${MOTIF_METHYLATION_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MOTIF_METHYLATION_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --n_permut 1000