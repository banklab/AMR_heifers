#!/bin/bash
#SBATCH --time=4:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=vcftools
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/4_run_vcftools_individual/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/4_run_vcftools_individual/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#4_run_vcftools_individual
#create dirs
WORKDIR="/data/users/aikiror/AMR/Code/step2"
OUTPUTDIR="${WORKDIR}/output/4_run_vcftools_individual"
OUTPUTFILE="with_vs_without"
mkdir -p ${OUTPUTDIR}
cd ${OUTPUTDIR}

#vcf with all the populations
VCF_FILE="${WORKDIR}/output/3.85_snippy_run_generated_script/core.vcf"

#load module
module load VCFtools/0.1.16-GCC-10.3.0

#lists with populations
LIST_wARG="${WORKDIR}/metadata_VCF_list/strains_gene_sus_list/SMN_TET_wARG.pop"
LIST_noARG="${WORKDIR}/metadata_VCF_list/strains_gene_sus_list/SMN_TET_no_ARG.pop"

WINDOW_SIZE=500000

# vcftools --vcf ${VCF_FILE} \
#     --weir-fst-pop ${LIST_wARG} \
#     --weir-fst-pop ${LIST_noARG} \
#     --fst-window-size ${WINDOW_SIZE} \
#     --out ${OUTPUTFILE}

vcftools --vcf ${VCF_FILE} \
    --weir-fst-pop ${LIST_wARG} \
    --weir-fst-pop ${LIST_noARG} \
    --out ${OUTPUTFILE}