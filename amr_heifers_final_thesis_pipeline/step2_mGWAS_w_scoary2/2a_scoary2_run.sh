#!/bin/bash
#SBATCH --time=0:45:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=8
#SBATCH --job-name=scoary2_analysis
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/logFiles/2a_scoary2_run/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/logFiles/2a_scoary2_run/error_%J.e

#runs scoary2 once per trait set, all against the same gene count table and tree
#trait files come from 1a_scoary_resistance_trait_files_prep.sh, run that first

set -euo pipefail
#uses gene_count.tsv instead of gene_matrix.txt, and gene_data_type 'gene-count:\t' instead of 'gene-list:,'
#uses the core_tree.newick file for phylogenetic correction
#also uses gene_info.tsv for scoary2 to get the gene names and descriptions

#directories
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step2_mGWAS_w_scoary2"
INPUTDIR="${PROJDIR}/input"
OUTPUTDIR="${WORKDIR}/output/random_pres_abse_2a_scoary2_run"
mkdir -p "${OUTPUTDIR}"

#copy the tree and the motif methylation traits into place
#motif traits are built elsewhere, not by the 1a prep script
#cp /data/users/${USER}/AMR/Code/files/scoary2_methylation_traits.csv "${WORKDIR}/output/1a_scoary_resistance_trait_files_prep/motif_methylation/motif_methylation_traits.csv"

#path to container
CONTAINER="${PROJDIR}/tools/scoary-2.sif"

#one output dir and one trait file per run, seven runs in total

#resistance vs pan-susceptible
RESISTANCE_DIR="${OUTPUTDIR}/traits_resistance"
RESISTANCE_TRAITS="${WORKDIR}/output/1a_scoary_resistance_trait_files_prep/resistance/traits_resistance.csv"

#MDR (3+ classes) vs not
MULTIDRUG_DIR="${OUTPUTDIR}/multidrug_resistance"
MULTIDRUG_RESISTANCE_TRAITS="${WORKDIR}/output/1a_scoary_resistance_trait_files_prep/resistance/traits_multidrug_resistance.csv"

#2+ drugs vs fewer
MORE_THAN_1_DRUG_DIR="${OUTPUTDIR}/more_than_1_drug_resistance"
MORE_THAN_1_DRUG_RESISTANCE_TRAITS="${WORKDIR}/output/1a_scoary_resistance_trait_files_prep/resistance/traits_more_than_1drug_resistance.csv"

#one trait per antibiotic, 16 antimicrobials tested for 
INDIVIDUAL_ANTIBIOTIC_DIR="${OUTPUTDIR}/individual_antibiotic_resistance"
INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS="${WORKDIR}/output/1a_scoary_resistance_trait_files_prep/resistance/traits_individual_antibiotics.csv"

#promoter methylated at all (>0 methylated)
METHYLATION_DIR="${OUTPUTDIR}/methylated_vs_unmethylated_trait"
METHYLATION_TRAITS="${WORKDIR}/output/1a_scoary_resistance_trait_files_prep/methylation/methylation_traits.csv"

#same promoters, stricter cutoff (>=2 methylated)
THRESHOLD_METHYLATION_DIR="${OUTPUTDIR}/threshold_methylation"
THRESHOLD_METHYLATION_TRAITS="${WORKDIR}/output/1a_scoary_resistance_trait_files_prep/threshold_methylation/methylation_traits.csv"

#motif-level methylation
MOTIF_METHYLATION_DIR="${OUTPUTDIR}/motif_methylation"
MOTIF_METHYLATION_TRAITS="/data/users/${USER}/AMR/Code/files/scoary2_methylation_traits.csv"

#shared inputs for every run below
#gene count table and gene info come from step1, tree is used for phylogenetic correction
GENE_COUNT="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_count.tsv"
#GENE_INFO="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_info.tsv"
CORE_TREE="/data/users/aikiror/AMR/amr_heifers_final_thesis_pipeline/files/core_tree.newick"
GENE_PRESENCE_ABSENCE="/data/users/aikiror/AMR/amr_heifers_final_thesis_pipeline/files/gene_presence_absence.csv"

#resistance=1, susceptible=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-list:,' \
    --traits ${RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${RESISTANCE_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000


#mdr=1, not=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-list:,' \
    --traits ${MULTIDRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MULTIDRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000


#more_than_1_drug_resistance=1, 1_drug=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-list:,' \
    --traits ${MORE_THAN_1_DRUG_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MORE_THAN_1_DRUG_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000

#individual resistance = 1, not =0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-list:,' \
    --traits ${INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${INDIVIDUAL_ANTIBIOTIC_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000

#methylation=1, unmethylated=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-list:,' \
    --traits ${METHYLATION_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${METHYLATION_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000

#threshold methylation=1, unmethylated=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-list:,' \
    --traits ${THRESHOLD_METHYLATION_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${THRESHOLD_METHYLATION_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000

#motif methylated=1, motif unmethylated=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_PRESENCE_ABSENCE} \
    --gene_data_type 'gene-list:,' \
    --traits ${MOTIF_METHYLATION_TRAITS} \
    --trait-data-type 'binary:,' \
    --outdir ${MOTIF_METHYLATION_DIR} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000