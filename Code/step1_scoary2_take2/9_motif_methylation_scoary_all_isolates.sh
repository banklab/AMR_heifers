#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=64G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=methyl_motif_scoary2
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/9_motif_methylation_scoary_all_isolates/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/9_motif_methylation_scoary_all_isolates/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#9_motif_methylation_scoary_all_isolates
#path to container
CONTAINER="/data/users/aikiror/AMR/Code/tools/scoary-2_latest.sif"

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/9_motif_methylation_scoary_all_isolates"
mkdir -p ${OUTPUTDIR}

#optional: gene_info - provides info on what role the gene plays
GENE_INFO="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_info.tsv"
CORE_TREE="${WORKDIR}/Code/files/core_tree.newick"

#w farmB
METHYLATION_DIR="${OUTPUTDIR}/motif_methylation_trait_w_farmB"
METHYLATION_TRAITS="${WORKDIR}/Code/files/scoary2_methylation_traits.csv"

GENE_COUNT="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2/combined/merged_gene_count.tsv"

#w/o farmB (1336, 1026)
METHYLATION_DIR_NO_B="${OUTPUTDIR}/motif_methylation_trait_no_farmB"
METHYLATION_TRAITS_NO_B="${WORKDIR}/Code/files/scoary2_methylation_traits_no_farmB.csv"

GENE_COUNT_NO_B="${WORKDIR}/Code/step1/output/7_filter_out_AMP_CHL_SMN(farmB)_prep_files/merged_gene_count.tsv"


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
    --n_permut 1000

#no farm B
#methylation=1, unmethylated=0
apptainer exec --bind /data/ ${CONTAINER} scoary2 --genes ${GENE_COUNT_NO_B} \
    --gene_data_type 'gene-count:\t' \
    --gene-info ${GENE_INFO} \
    --traits ${METHYLATION_TRAITS_NO_B} \
    --trait-data-type 'binary:,' \
    --outdir ${METHYLATION_DIR_NO_B} \
    --multiple_testing 'fdr_bh:0.1' \
    --trait_wise_correction True \
    --newicktree ${CORE_TREE} \
    --n_permut 1000