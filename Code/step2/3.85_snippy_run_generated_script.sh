#!/bin/bash
#SBATCH --time=4:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=snippy_multi
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/3.85_snippy_run_generated_script/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/3.85_snippy_run_generated_script/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#3.85_snippy_run_generated_script
OUTPUTDIR="/data/users/aikiror/AMR/Code/step2/output/3.85_snippy_run_generated_script"
mkdir -p ${OUTPUTDIR}
cd ${OUTPUTDIR}

#path to miniconda
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate snippy environment
conda activate ${SNIPPY_ENV}

#adding snippyAMR binaries to path so that generated script will have access to it as well
export PATH="/home/aikiror/miniconda3/envs/snippyAMR/bin:$PATH"

sh /data/users/aikiror/AMR/Code/step2/output/3.75_snippy_multi_run_genbank/snippy_multi_run_me.sh