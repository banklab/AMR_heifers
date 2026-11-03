#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=SMN_TET_snippy_multi
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/8a_snippy_multi_run_w_1529gbk_and_1527gbk_on_SMN_TET/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/8a_snippy_multi_run_w_1529gbk_and_1527gbk_on_SMN_TET/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#- run on multiple isolates, with one of the isolate genomes as the reference 
#snippy multi - run on multiple isolates, with one of the isolate genomes as the reference 

#/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/8a_snippy_multi_run_w_1529gbk_and_1527gbk_on_SMN_TET.sh

set -euo pipefail
cpu_for_script=12 #less than set up

#environment 
SNIPPY_ENV="snippyAMR"

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET"
OUTPUTDIR="${WORKDIR}/output/8a_snippy_multi_run_w_1529gbk_on_SMN_TET"
#snippy will make the outputdir
mkdir -p ${OUTPUTDIR}

OUTPUTDIR_1527="${OUTPUTDIR}/gbk_1527_as_ref"
OUTPUTDIR_1529="${OUTPUTDIR}/gbk_1529_as_ref"

#input
#reference genome in fasta format
REFERENCE_FASTA="${PROJDIR}/Code/step2/output/1_minimap2_generate_fasta_index/1527_as_reference.fasta"

#reference genbanks - will also enable snpeff run
GBK_1527_REF="${PROJDIR}/Code/files/annota_output_w_gff/annotation_output_1527/1527.gbk"
GBK_1529_REF="${PROJDIR}/Code/files/annota_output_w_gff/annotation_output_1529/1529.gbk"

#folder to put results in - see outputdir above

#snippy list of ST10 isolates + susceptible from farm 10A (1527)
SNIPPY_LIST="${WORKDIR}/files/snippy_sample_list_ST10.tab"

#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate snippy environment
conda activate ${SNIPPY_ENV}

#run snippy multi w 1527 as reference
snippy-multi ${SNIPPY_LIST} \
    --ref ${GBK_1527_REF} \
    --cpus ${cpu_for_script} > "${OUTPUTDIR_1527}/snippy_multi_run_me_ref_1527gbk.sh"

#run generated script
cd ${OUTPUTDIR_1527}

#adding snippyAMR binaries to path so that generated script will have access to it as well
export PATH="/home/aikiror/miniconda3/envs/snippyAMR/bin:$PATH"

sh ${OUTPUTDIR_1527}/snippy_multi_run_me_ref_1527gbk.sh


#run snippy multi w 1529 as reference
snippy-multi ${SNIPPY_LIST} \
    --ref ${GBK_1529_REF} \
    --cpus ${cpu_for_script} > "${OUTPUTDIR_1529}/snippy_multi_run_me_ref_1529gbk.sh"

#run generated script
cd ${OUTPUTDIR_1529}

#adding snippyAMR binaries to path so that generated script will have access to it as well
export PATH="/home/aikiror/miniconda3/envs/snippyAMR/bin:$PATH"

sh ${OUTPUTDIR_1529}/snippy_multi_run_me_ref_1529gbk.sh