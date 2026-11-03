#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=32gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=ensembl_vep
#SBATCH --output=/data/users/aikiror/AMR/Code/step3_ensembl/logFiles/1a_ensembl_vep/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step3_ensembl/logFiles/1a_ensembl_vep/error_%J.e
#SBATCH --partition=pibu_el8

#ensembl variant effect predictor (vep) annotation of vcf files

#direct where tmp files will be stored 
echo ${SCRATCH}
export APPTAINER_TMPDIR=${SCRATCH}
#mkdir -p ${SCRATCH}/vep_tmp_cache

#export VEP_CACHE=0

WORKDIR="/data/users/aikiror/AMR/Code"
#snippy output
VCF_FILE_HAPLOID="${WORKDIR}/step2/output/3.85_snippy_run_generated_script/core.vcf.gz"
FASTA_1527_REFERENCE="${WORKDIR}/files/fasta_files_per_heifer/1527.fasta"
GFF_1527_REFERENCE="${WORKDIR}/alt_step2_vcftools_fst/output/5a_sort_and_tabix_gff/1527_clean_sorted.gff.gz" #tbi also at location
OUTPUTDIR="${WORKDIR}/step3_ensembl/output/1a_ensembl_vep"
mkdir -p ${OUTPUTDIR}

CONTAINER="${WORKDIR}/tools/ensembl-vep_latest.sif"

apptainer exec --bind /data/ ${CONTAINER} \
    vep --input_file ${VCF_FILE_HAPLOID} \
    --format vcf \
    --fasta ${FASTA_1527_REFERENCE} \
    --gff ${GFF_1527_REFERENCE} \
    --output_file ${OUTPUTDIR}/variant_effect_output.txt \
    --tab 