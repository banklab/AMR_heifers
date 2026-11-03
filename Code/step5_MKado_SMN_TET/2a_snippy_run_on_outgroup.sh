#!/bin/bash
#SBATCH --time=2:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=snippy_multi
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/2a_snippy_run_on_outgroup/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/2a_snippy_run_on_outgroup/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#2 individual snippy runs on outgroups with same isolate as reference fasta as in 2a_snippy_multi_run_on_isolates_w_fasta.sh

#/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/2a_snippy_run_on_outgroup.sh
set -euo pipefail

#environment 
SNIPPY_ENV="snippyAMR"

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET"
OUTGROUP1_OUTPUTDIR="${WORKDIR}/output/2a_snippy_run_on_outgroups/e_albertii_outgroup1"
OUTGROUP2_OUTPUTDIR="${WORKDIR}/output/2a_snippy_run_on_outgroups/e_fergusonii_outgroup2"
#snippy will make the outputdir
#mkdir -p ${OUTPUTDIR}

#input
#reference genome in fasta format
REFERENCE_FASTA="${PROJDIR}/Code/step2/output/1_minimap2_generate_fasta_index/1527_as_reference.fasta"

#e.albertii
OUTGROUP1_FASTA="${WORKDIR}/files/data/GCF_016904755.1/cds_from_genomic.fna"
#e.fergusonii
OUTGROUP2_FASTA="${PROJDIR}/Code/step4_MKtest/files/e_fergusonii_outgroup/data/GCF_020097475.1/GCF_020097475.1_ASM2009747v1_genomic.fna"


#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate snippy environment
conda activate ${SNIPPY_ENV}

#run snippy
#outgroup1 run
snippy --outdir ${OUTGROUP1_OUTPUTDIR} \
    --ref ${REFERENCE_FASTA} \
    --ctgs ${OUTGROUP1_FASTA}

#outgroup2 run
snippy --outdir ${OUTGROUP2_OUTPUTDIR} \
    --ref ${REFERENCE_FASTA} \
    --ctgs ${OUTGROUP2_FASTA}

