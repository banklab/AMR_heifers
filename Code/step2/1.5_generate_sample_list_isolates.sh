#!/bin/bash
#SBATCH --time=00:10:00
#SBATCH --mem=2G
#SBATCH --cpus-per-task=1
#SBATCH --job-name=sample_list
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/1.5_generate_sample_list_isolates/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/1.5_generate_sample_list_isolates/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#1.5_generate_sample_list_isolates
#generate a sample list of the paths to isolate fastas -> absolute paths

#dirs
WORKDIR="/data/users/aikiror/AMR"
ISOLATE_FASTA_DIR="${WORKDIR}/Code/files/fasta_files_per_heifer"
OUTPUTDIR="${WORKDIR}/Code/step2/output/1.5_generate_sample_list_isolates"
mkdir -p ${OUTPUTDIR}

OUTPUTFILE="${OUTPUTDIR}/isolate_fasta_paths.tsv"

ls -d ${ISOLATE_FASTA_DIR}/* > ${OUTPUTFILE}

echo -e "Done"
