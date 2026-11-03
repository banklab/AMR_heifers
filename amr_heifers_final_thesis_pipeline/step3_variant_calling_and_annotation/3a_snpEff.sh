#!/bin/bash
#SBATCH --time=0:10:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snpEff
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/3a_snpEff/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step3_variant_calling_and_annotation/logFiles/3a_snpEff/error_%J.e

#this script annotates the snippy-core VCF with snpEff, using the same reference
#database snippy built per isolate, then extracts the annotation fields to a flat TSV
set -euo pipefail
SNIPPY_ENV="snippyAMR"

#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step3_variant_calling_and_annotation"
OUTPUTDIR="${WORKDIR}/output/3a_snpEff"
#core VCF from snippy-core: variant sites callable across all isolates, in 1527 coordinates
SNIPPY_CORE_VCF="${WORKDIR}/output/2a_snippy_multi_run_genbank/core.vcf.gz"
#any per-isolate snippy output dir will do - each contains the same reference/ database
#built from the 1527 GenBank, so 617 is an arbitrary but stable pick
PATH_TO_SNPEFF_CONFIG="${WORKDIR}/output/2a_snippy_multi_run_genbank/617"

mkdir -p ${OUTPUTDIR}

#kinda like running in the terminal;
#path to where conda lives:
#resolved rather than hardcoded, and conda info --base can't be used here:
#in a batch shell it returns /usr before conda.sh has been sourced
CONDA_BASE="${CONDA_BASE:-$HOME/miniconda3}"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || CONDA_BASE="$HOME/miniforge3"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || { echo "conda.sh not found" >&2; exit 1; }
source "${CONDA_BASE}/etc/profile.d/conda.sh"

#activate snippy environment
conda activate ${SNIPPY_ENV} #snpEff is installed in the snippyAMR environment

#location of snpeff.contig and reference database. its the sames reference database used for all the isolates as it is generated from 1527
#path to reference/snpef.config and ref
#the cd is load-bearing: -c and -dataDir below are relative to this directory
cd ${PATH_TO_SNPEFF_CONFIG}

#utilizing the same snpEff flags snippy used for annotation of the core.vcf file. So that the annotation is consistent with what snippy validated per isolate
#-noLog: no phone-home; -noStats: skip the HTML summary
#-no-downstream/-no-upstream/-no-utr: drop annotations outside the coding sequence,
#  which in a compact bacterial genome would otherwise tag nearly every variant
#'ref' is the genome name snippy registered in its snpeff.config
snpEff ann -noLog -noStats -no-downstream -no-upstream -no-utr \
    -c reference/snpeff.config \
    -dataDir . \
    ref \
    ${SNIPPY_CORE_VCF} \
    > ${OUTPUTDIR}/core_annotated.vcf


