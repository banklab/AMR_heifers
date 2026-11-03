#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=MKado
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/5b_mkado_test/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/5b_mkado_test/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#run MKado test

#/data/users/aikiror/AMR/Code/step4_MKtest/5b_mkado_test.sh
set -euo pipefail

#environment 
MKADO_ENV="mkado"

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"
OUTPUTDIR="${WORKDIR}/output/5b_mkado_test/e_albertii_outgroup1_run"
#snippy will make the outputdir
mkdir -p ${OUTPUTDIR}

cd ${OUTPUTDIR}

#input
COMBINED_FASTA="${WORKDIR}/output/5a_extract_candidate_gene_MKado/BDFCGIOG_02137_pheT/BDFCGIOG_02137_pheT_combined.fasta"
#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate mkado environment
conda activate ${MKADO_ENV}

mkado test \
    ${COMBINED_FASTA} \
    -i "ISO" \
    -o "EALB"