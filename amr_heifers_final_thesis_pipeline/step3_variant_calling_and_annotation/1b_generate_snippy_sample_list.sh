#!/bin/bash
#SBATCH --array=1-19
#SBATCH --time=00:05:00
#SBATCH --mem=2G
#SBATCH --cpus-per-task=1
#SBATCH --job-name=sample_list
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/Code/step3_variant_calling_and_annotation/logFiles/1b_generate_snippy_sample_list/output_%A_%a.o
#SBATCH --error=/data/users/%u/AMR/Code/step3_variant_calling_and_annotation/logFiles/1b_generate_snippy_sample_list/error_%A_%a.e

#generate a sample list of the paths to isolate fastas -> absolute paths

#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step3_variant_calling_and_annotation"
ISOLATE_FASTA_PATHS="${WORKDIR}/output/1a_generate_list_of_isolate_paths/isolate_fasta_paths.tsv"
OUTPUTDIR="${WORKDIR}/output/1b_generate_snippy_sample_list"
mkdir -p ${OUTPUTDIR}

OUTPUT_FILE="${OUTPUTDIR}/snippy_sample_list.tab"
#path to isolate -> get from samplelist and array task id
ISOLATE_PATH=$(awk -v line=$SLURM_ARRAY_TASK_ID 'NR==line{print $0; exit}' $ISOLATE_FASTA_PATHS)
#basename file_path suffix > name of file
ISOLATE=`basename ${ISOLATE_PATH} .fasta`

#append to file
echo -e "${ISOLATE}\t${ISOLATE_PATH}" >> ${OUTPUT_FILE}

echo -e "Done"