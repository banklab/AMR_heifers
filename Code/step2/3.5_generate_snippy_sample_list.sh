#!/bin/bash
#SBATCH --array=1-19
#SBATCH --time=00:20:00
#SBATCH --mem=2G
#SBATCH --cpus-per-task=1
#SBATCH --job-name=sample_list
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/3.5_generate_snippy_sample_list/output_%A_%a.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/3.5_generate_snippy_sample_list/error_%A_%a.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#3.5_generate_snippy_sample_list
#generate a sample list of the paths to isolate fastas -> absolute paths

#dirs
WORKDIR="/data/users/aikiror/AMR"
ISOLATE_FASTA_PATHS="${WORKDIR}/Code/step2/output/1.5_generate_sample_list_isolates/isolate_fasta_paths.tsv"
OUTPUTDIR="${WORKDIR}/Code/step2/output/3.5_generate_snippy_sample_list"
mkdir -p ${OUTPUTDIR}

OUTPUT_FILE="${OUTPUTDIR}/snippy_sample_list.tab"
#path to isolate -> get from samplelist and array task id
ISOLATE_PATH=$(awk -v line=$SLURM_ARRAY_TASK_ID 'NR==line{print $0; exit}' $ISOLATE_FASTA_PATHS)
#basename file_path suffix > name of file
ISOLATE=`basename ${ISOLATE_PATH} .fasta`

#append to file
echo -e "${ISOLATE}\t${ISOLATE_PATH}" >> ${OUTPUT_FILE}

echo -e "Done"