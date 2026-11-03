#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=decompose_multi_allelic_sites
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/3a_decompose_multi_allelic_sites/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/3a_decompose_multi_allelic_sites/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#2 individual snippy runs on outgroups with same isolate as reference fasta as in 2a_snippy_multi_run_on_isolates_w_fasta.sh

#/data/users/aikiror/AMR/Code/step4_MKtest/3a_decompose_multi_allelic_sites.sh
set -euo pipefail

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"
OUTPUTDIR="${WORKDIR}/output/3a_decompose_multi_allelic_sites"
mkdir -p ${OUTPUTDIR}

#just vcf; output from snippy not bgzipped
VCF_SNIPPY_FROM_FASTA="${WORKDIR}/output/2a_snippy_multi_run_on_isolates_w_fasta/core.vcf"
REFERENCE_FASTA="${PROJDIR}/Code/step2/output/1_minimap2_generate_fasta_index/1527_as_reference.fasta"

#should be bgzipped after running this script
NEW_VCF_NAME_AND_PATH="${OUTPUTDIR}/isolates_decomposed_from_snippy_fasta.vcf.gz"

GFF_REF_ANNOTATION="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/4a_generate_clean_gff_1527/1527_clean.gff"

#load BCFtools
module load BCFtools/1.12-GCC-10.3.0

#bgzip vcf
#bgzip ${VCF_SNIPPY_FROM_FASTA}
#decompose multi-allelic sites in the vcf file; and rename the output vcf
bcftools norm -m- ${VCF_SNIPPY_FROM_FASTA} -Oz -o ${NEW_VCF_NAME_AND_PATH}

#index the decomposed vcf file
tabix -p vcf ${NEW_VCF_NAME_AND_PATH}

#load samtools
module load SAMtools/1.13-GCC-10.3.0

#index the reference fasta file
samtools faidx ${REFERENCE_FASTA}

bgzip ${GFF_REF_ANNOTATION}