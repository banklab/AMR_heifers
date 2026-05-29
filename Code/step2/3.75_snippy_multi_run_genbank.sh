#!/bin/bash
#SBATCH --time=0:20:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snippy_multi
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/3.75_snippy_multi_run_genbank/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/3.75_snippy_multi_run_genbank/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#3.25_snippy_run_w_genbank - 1 file
#3.75_snippy_multi_run_genbank
#environment 
SNIPPY_ENV="snippyAMR"

#dirs
WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step2/output/3.75_snippy_multi_run_genbank"
#snippy will make the outputdir
mkdir -p ${OUTPUTDIR}

#input
#reference genome in fasta or genbank format
REFERENCE_FASTA="${WORKDIR}/Code/step2/output/1_minimap2_generate_fasta_index/1527_as_reference.fasta"

#folder to put results in - see outputdir above

#snippy list of isolates
SNIPPY_LIST="${WORKDIR}/Code/step2/output/3.5_generate_snippy_sample_list/snippy_sample_list.tab"

#genbak of reference genome:
REF_GENBANK="${WORKDIR}/Code/files/annota_output_w_gff/1527/annotation_output_1527/1527.gbk"

#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate snippy environment
conda activate ${SNIPPY_ENV}

#run snippy
snippy-multi ${SNIPPY_LIST} \
    --ref ${REF_GENBANK} \
    --cpus 12 > "${OUTPUTDIR}/snippy_multi_run_me.sh"

# snippy-multi --help
# SYNOPSIS
#     Automatically run Snippy on a set of isolates
# USAGE
#     snippy-multi <isolates.tab> [snippy_options ...]
# ISOLATES
#     Tab separated file can take PE reads, SE reads, or contigs.
#       <ID> <tab> <R1.f[ast]q[.gz]> <tab> <R2.f[ast]q[.gz]>
#       <ID> <tab> <SE.f[ast]q[.gz]>
#       <ID> <tab> <contigs.[fa,fasta.fna]
#     Lines beginning with '#' will be ignored.
# HOMEPAGE
#     http://github.com/tseemann/snippy