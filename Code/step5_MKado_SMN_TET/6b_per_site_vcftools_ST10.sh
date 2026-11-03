#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=1
#SBATCH --job-name=persite_vcftools
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/6b_per_site_vcftools_ST10/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/6b_per_site_vcftools_ST10/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


#/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/6b_per_site_vcftools_ST10.sh

set -euo pipefail

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET"
OUTPUTDIR="${WORKDIR}/output/6b_per_site_vcftools_ST10"
PI_OUTPUTDIR="${OUTPUTDIR}/pi_per_site"
FST_OUTPUTDIR="${OUTPUTDIR}/fst_per_site"

#outputdir
mkdir -p ${OUTPUTDIR} ${PI_OUTPUTDIR} ${FST_OUTPUTDIR}

cd ${OUTPUTDIR}

#bgzipped VCF file from alt_step2_vcftools_fst 
DIPLOID_VCF="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/output/1a_convert_haploid_to_diploid/converted_to_diploid_vcf"

#pop files for the different comparisons - based on resistance phenotype
POP_FOLDER_ST10_comp="${PROJDIR}/Code/step2/metadata_VCF_list/ST10_comp"

#each is just a text file with one sample name per line, corresponding to the samples in the VCF file; e.g. AMP_CHL_SMN.pop: 1026\n 1336
POP_FILE_ST10_sus="${POP_FOLDER_ST10_comp}/ST10_sus.pop"
POP_FILE_ST10_res="${POP_FOLDER_ST10_comp}/ST10_res.pop"


#vcfs by population generated in 3a_separate_vcf_by_pop.sh
VCFS_BY_POP_FOLDER="${PROJDIR}/Code/alt_step2_vcftools_fst/output/3d_separate_vcf_by_ST10"

VCF_ST10_sus="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_ST10_sus.vcf.gz"
VCF_ST10_res="${VCFS_BY_POP_FOLDER}/converted_to_diploid_filtered_for_ST10_res.vcf.gz"

#load vcftools module
module load VCFtools/0.1.16-GCC-10.3.0

##FST  
#SMN-TET comparison ST10 susceptible vs ST10 resistant
vcftools --gzvcf ${DIPLOID_VCF} \
    --weir-fst-pop ${POP_FILE_ST10_sus} \
    --weir-fst-pop ${POP_FILE_ST10_res} \
    --out ${FST_OUTPUTDIR}/fst_ST10_sus_vs_ST10_res


##PI
vcftools --gzvcf ${VCF_ST10_sus} \
    --site-pi \
    --out ${PI_OUTPUTDIR}/pi_stats_ST10_sus

vcftools --gzvcf ${VCF_ST10_res} \
    --site-pi \
    --out ${PI_OUTPUTDIR}/pi_stats_ST10_res