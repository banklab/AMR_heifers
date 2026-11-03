#!/bin/bash
#SBATCH --time=0:15:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=extract_candidate_gene_ffn
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/7a_extract_candidate_gene_ffn/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/7a_extract_candidate_gene_ffn/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#/data/users/aikiror/AMR/Code/step4_MKtest/7a_extract_candidate_gene_ffn.sh

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"
OUTPUTDIR="${WORKDIR}/output/7a_extract_candidate_gene_ffn"
mkdir -p "$OUTPUTDIR"

FFN_1527="${PROJDIR}/Code/files/annota_output_w_gff/annotation_output_1527/1527.ffn"
OUTPUT_FFN="${OUTPUTDIR}/candidate_genes_raw.ffn"

#list of the locus tags of the candidate genes to extract from 1527.ffn
CANDIDATE_GENES_LOCUS_TAGS="${PROJDIR}/Code/redo_altStep2_w_smaller_window_size/output/4c_filter_gff_hits_for_locus_tags/locus_tags/master_gene_list.txt"

module load SAMtools/1.13-GCC-10.3.0

#indexing the ffn file for faster searching
samtools faidx ${FFN_1527}

#looks for the locus tags in the candidate_genes.txt file and extracts the corresponding sequences from 1527.ffn, writing them to candidate_genes_raw.ffn
samtools faidx ${FFN_1527} $(cat ${CANDIDATE_GENES_LOCUS_TAGS}) > ${OUTPUT_FFN}

sed -E 's/^>([^ ]+).*/>\1/' ${OUTPUT_FFN} > ${OUTPUTDIR}/candidate_genes.ffn
