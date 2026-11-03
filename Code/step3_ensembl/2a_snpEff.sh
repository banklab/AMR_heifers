#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snpEff
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step3_ensembl/logFiles/2a_snpEff/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step3_ensembl/logFiles/2a_snpEff/error_%J.e


SNIPPY_ENV="snippyAMR"

#dirs
WORKDIR="/data/users/aikiror/AMR/Code"
OUTPUTDIR="${WORKDIR}/step3_ensembl/output/2a_snpEff"
SNIPPY_CORE_VCF="${WORKDIR}/step2/output/3.85_snippy_run_generated_script/core.vcf"
PATH_TO_SNPEFF_CONFIG="${WORKDIR}/step2/output/3.85_snippy_run_generated_script/617"

mkdir -p ${OUTPUTDIR}

#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate snippy environment
conda activate ${SNIPPY_ENV} #snpEff is installed in the snippyAMR environment

#location of snpeff.contig and reference database. its the sames reference database used for all the isolates as it is generated from 1527
#path to reference/snpef.config and ref 
cd ${PATH_TO_SNPEFF_CONFIG}

#utilizing the same snpEff flags snippy used for annotation of the core.vcf file. So that the annotation is consistent with what snippy validated per isolate
snpEff ann -noLog -noStats -no-downstream -no-upstream -no-utr \
    -c reference/snpeff.config \
    -dataDir . \
    ref \
    ${SNIPPY_CORE_VCF} \
    > ${OUTPUTDIR}/core_annotated.vcf

# SnpSift extractFields ${OUTPUTDIR}/core_annotated.vcf \
#     CHROM POS REF ALT "ANN[*].EFFECT" "ANN[*].GENE" "ANN[*].IMPACT" \
#     > ${OUTPUTDIR}/core_annotated_fields.tsv

SnpSift extractFields ${OUTPUTDIR}/core_annotated.vcf \
    CHROM POS REF ALT 'ANN[*].EFFECT' 'ANN[*].IMPACT' 'ANN[*].GENE' 'ANN[*].HGVS_C' 'ANN[*].HGVS_P' \
    > ${OUTPUTDIR}/snpeff_variants.tsv

cut -f5 ${OUTPUTDIR}/core_annotated_fields.tsv | sort | uniq -c > ${OUTPUTDIR}/core_annotated_fields_effects_count.txt