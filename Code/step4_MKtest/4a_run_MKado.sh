#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=MKado
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/4a_run_MKado/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/4a_run_MKado/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#run MKado on the decomposed vcf file from 3a_decompose_multi_allelic_sites.sh

#/data/users/aikiror/AMR/Code/step4_MKtest/4a_run_MKado.sh
set -euo pipefail

#environment 
MKADO_ENV="mkado"

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"
OUTPUTDIR="${WORKDIR}/output/4a_run_MKado/e_albertii_outgroup1_run"
#snippy will make the outputdir
mkdir -p ${OUTPUTDIR}

cd ${OUTPUTDIR}

#input
#reference genome in fasta format
REFERENCE_FASTA="${PROJDIR}/Code/step2/output/1_minimap2_generate_fasta_index/1527_as_reference.fasta"
GFF_REF_ANNOTATION="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/4a_generate_clean_gff_1527/1527_clean.gff.gz"
ISOLATES_VCF="${WORKDIR}/output/3a_decompose_multi_allelic_sites/isolates_decomposed_from_snippy_fasta.vcf.gz"
E_ALBERTII_OUTGROUP_VCF="${WORKDIR}/output/2b_snippy_run_on_outgroups/e_albertii_outgroup1/snps.vcf.gz"


#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate mkado environment
conda activate ${MKADO_ENV}

mkado vcf \
    --vcf ${ISOLATES_VCF} \
    --outgroup-vcf ${E_ALBERTII_OUTGROUP_VCF} \
    --ref ${REFERENCE_FASTA} \
    --gff ${GFF_REF_ANNOTATION} \
    --code-table 11
    --verbose
