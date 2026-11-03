#!/bin/bash
#SBATCH --time=2:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=snippy_multi
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/2a_snippy_multi_run_on_isolates_w_fasta/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/2a_snippy_multi_run_on_isolates_w_fasta/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#snippy multi - run on multiple isolates, with one of the isolate genomes as the reference fasta

#/data/users/aikiror/AMR/Code/step4_MKtest/2a_snippy_multi_run_on_isolates_w_fasta
set -euo pipefail
cpu_for_script=12 #less than set up

#environment 
SNIPPY_ENV="snippyAMR"

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"
OUTPUTDIR="${WORKDIR}/output/2a_snippy_multi_run_on_isolates_w_fasta"
#snippy will make the outputdir
mkdir -p ${OUTPUTDIR}

#input
#reference genome in fasta format
REFERENCE_FASTA="${PROJDIR}/Code/step2/output/1_minimap2_generate_fasta_index/1527_as_reference.fasta"

#folder to put results in - see outputdir above

#snippy list of isolates
SNIPPY_LIST="${PROJDIR}/Code/step2/output/3.5_generate_snippy_sample_list/snippy_sample_list.tab"

#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate snippy environment
conda activate ${SNIPPY_ENV}

#run snippy
snippy-multi ${SNIPPY_LIST} \
    --ref ${REFERENCE_FASTA} \
    --cpus ${cpu_for_script} > "${OUTPUTDIR}/snippy_multi_run_me.sh"


#run generated script
cd ${OUTPUTDIR}

#adding snippyAMR binaries to path so that generated script will have access to it as well
export PATH="/home/aikiror/miniconda3/envs/snippyAMR/bin:$PATH"

sh ${OUTPUTDIR}/snippy_multi_run_me.sh