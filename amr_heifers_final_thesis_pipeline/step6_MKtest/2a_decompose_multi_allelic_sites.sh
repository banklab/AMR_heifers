#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=decompose_multi_allelic_sites
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/logFiles/2a_decompose_multi_allelic_sites/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/logFiles/2a_decompose_multi_allelic_sites/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#2 decomposes multi-allelic sites using bcftools
set -euo pipefail

#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step6_MKtest"
OUTPUTDIR="${WORKDIR}/output/2a_decompose_multi_allelic_sites"
mkdir -p ${OUTPUTDIR}

#just vcf; output from snippy not bgzipped
VCF_SNIPPY_FROM_FASTA="${WORKDIR}/output/1a_snippy_multi_run_on_isolates_w_fasta/core.vcf"

REFERENCE_FASTA="${PROJDIR}/files/fasta_per_heifer/1527.fasta"

#should be bgzipped after running this script
NEW_VCF_NAME_AND_PATH="${OUTPUTDIR}/isolates_decomposed_from_snippy_fasta.vcf.gz"

GFF_REF_ANNOTATION="${PROJDIR}/step4_VCFtools_analysis/output/1e_generate_clean_gff_1527/1527_clean.gff"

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