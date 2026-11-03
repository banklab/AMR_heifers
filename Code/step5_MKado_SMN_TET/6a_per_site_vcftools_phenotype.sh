#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=1
#SBATCH --job-name=persite_vcftools
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/6a_per_site_vcftools_phenotype/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/6a_per_site_vcftools_phenotype/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


#/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/6a_per_site_vcftools_phenotype.sh

set -euo pipefail

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET"
OUTPUTDIR="${WORKDIR}/output/6a_per_site_vcftools_phenotype"
PI_OUTPUTDIR="${OUTPUTDIR}/pi_per_site"
FST_OUTPUTDIR="${OUTPUTDIR}/fst_per_site"

#outputdir
mkdir -p ${OUTPUTDIR} ${PI_OUTPUTDIR} ${FST_OUTPUTDIR}

cd ${OUTPUTDIR}

#bgzipped VCF file from alt_step2_vcftools_fst 
DIPLOID_VCF="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/1a_convert_haploid_to_diploid/converted_to_diploid_vcf"

#pop files for the different comparisons - based on resistance phenotype
POP_FOLDER_strains_gene_sus="${PROJDIR}/Code/step2/metadata_VCF_list/strains_gene_sus_list"
POP_FILE_AMP_CHL_SMN="${POP_FOLDER_strains_gene_sus}/AMP_CHL_SMN.pop"
POP_FILE_SMN_TET_no_ARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_no_ARG.pop"
POP_FILE_SMN_TET_wARG="${POP_FOLDER_strains_gene_sus}/SMN_TET_wARG.pop"
POP_FILE_sus="${POP_FOLDER_strains_gene_sus}/susceptible.pop"


#vcfs by population generated in 3a_separate_vcf_by_pop.sh
VCFS_BY_POP_FOLDER="${PROJDIR}/Code/alt_step2_vcftools_fst/output/3a_separate_vcf_by_pop"
VCF_AMP_CHL_SMN="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_AMP_CHL_SMN.vcf.gz"
VCF_SMN_TET_no_ARG="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_SMN_TET_no_ARG.vcf.gz"
VCF_SMN_TET_wARG="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_SMN_TET_wARG.vcf.gz"
VCF_sus="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_susceptible.vcf.gz"


#load vcftools module
module load VCFtools/0.1.16-GCC-10.3.0

##FST  
#SMN-TET comparison noARG vs wARG
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --out ${FST_OUTPUTDIR}/fst_SMN_TETnoARG_vs_SMNTETwARG

#SMN-TET noARG vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --out ${FST_OUTPUTDIR}/fst_SMN_TETnoARG_vs_sus

#SMN-TET noARG vs AMP-CHL-SMN
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_no_ARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --out ${FST_OUTPUTDIR}/fst_SMN_TETnoARG_vs_AMP_CHL_SMN

#SMN-TET wARG vs AMP-CHL-SMN
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --out ${FST_OUTPUTDIR}/fst_SMN_TETwARG_vs_AMP_CHL_SMN

#AMP-SMN-CHL vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_AMP_CHL_SMN} \
    --weir-fst-pop ${POP_FILE_sus} \
    --out ${FST_OUTPUTDIR}/fst_AMP_CHL_SMN_vs_sus

#SMN-TET wARG vs sus
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_SMN_TET_wARG} \
    --weir-fst-pop ${POP_FILE_sus} \
    --out ${FST_OUTPUTDIR}/fst_SMN_TETwARG_vs_sus


##PI
vcftools --gzvcf ${VCF_AMP_CHL_SMN} \
    --site-pi \
    --out ${PI_OUTPUTDIR}/pi_stats_AMP_CHL_SMN

vcftools --gzvcf ${VCF_SMN_TET_no_ARG} \
    --site-pi \
    --out ${PI_OUTPUTDIR}/pi_stats_SMN_TET_no_ARG

vcftools --gzvcf ${VCF_SMN_TET_wARG} \
    --site-pi \
    --out ${PI_OUTPUTDIR}/pi_stats_SMN_TET_wARG

vcftools --gzvcf ${VCF_sus} \
    --site-pi \
    --out ${PI_OUTPUTDIR}/pi_stats_susceptible