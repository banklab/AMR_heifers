#!/bin/bash
#SBATCH --time=00:5:00
#SBATCH --mem=2G
#SBATCH --cpus-per-task=1
#SBATCH --job-name=path_list
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/1a_generate_list_of_isolate_paths/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/1a_generate_list_of_isolate_paths/error_%J.e

set -euo pipefail

#directories
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step3_variant_calling_and_annotation"
INPUTDIR="${PROJDIR}/input"
OUTPUTDIR="${WORKDIR}/output/1a_generate_list_of_isolate_paths"
mkdir -p ${OUTPUTDIR}

ISOLATE_FASTA_DIR="${PROJDIR}/files/fasta_per_heifer"

OUTPUTFILE="${OUTPUTDIR}/isolate_fasta_paths.tsv"

ls -d ${ISOLATE_FASTA_DIR}/* > ${OUTPUTFILE}

echo -e "Done"
