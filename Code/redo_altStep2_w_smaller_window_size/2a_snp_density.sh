#!/bin/bash
#SBATCH --time=4:00:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=snp_density
#SBATCH --output=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/2a_snp_density/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/2a_snp_density/error_%J.e
#SBATCH --partition=pibu_el8

#2a_snp_density per window

#pseudodiploid vcf file
WORKDIR="/data/users/aikiror/AMR/Code"
VCF_FILE="${WORKDIR}/alt_step2_vcftools_fst/output/1a_convert_haploid_to_diploid/converted_to_diploid_vcf"
OUTPUT_DIR="${WORKDIR}/redo_altStep2_w_smaller_window_size/output/2a_snp_density"

# WINDOW_SIZE=5000
# WINDOW_SIZE=10000
# WINDOW_SIZE=25000
# WINDOW_SIZE=30000
# WINDOW_SIZE=40000
#WINDOW_SIZE=50000
# WINDOW_SIZE=20000
WINDOW_SIZE=15000

mkdir -p ${OUTPUT_DIR}

#change dir to outputdir
cd ${OUTPUT_DIR}

module load VCFtools/0.1.16-GCC-10.3.0

#will calc the number and density of SNPs in bins of size WINDOW_SIZE
vcftools --gzvcf ${VCF_FILE} \
  --SNPdensity ${WINDOW_SIZE} \
  --out snp_density_output_${WINDOW_SIZE}bp