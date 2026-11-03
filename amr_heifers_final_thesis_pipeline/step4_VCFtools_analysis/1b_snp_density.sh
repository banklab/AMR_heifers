#!/bin/bash
#SBATCH --time=4:00:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=snp_density
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1b_snp_density/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1b_snp_density/error_%J.e
#SBATCH --partition=pibu_el8

#this script calculates the number and density of SNPs in bins of a specified size (in bp) across the genome using VCFtools. The input is a diploid VCF file, which is generated from a haploid VCF file in the previous step (1a_convert_haploid_to_diploid.sh). The output will be written to the specified output directory.
set -euo pipefail
#1b_snp_density per window
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/1b_snp_density"
mkdir -p "${OUTPUTDIR}"

#pseudodiploid vcf file
VCF_FILE="${WORKDIR}/output/1a_convert_haploid_to_diploid/converted_to_diploid.vcf.gz"

#window sizes in bp - add or remove freely, loop picks them all up
WINDOW_SIZES=(5000 10000 15000 20000 25000 30000 40000 50000)

#change dir to outputdir
cd "${OUTPUTDIR}"

module load VCFtools/0.1.16-GCC-10.3.0

#one vcftools run per window size
for WINDOW_SIZE in "${WINDOW_SIZES[@]}"; do

  echo "***** SNP density, window ${WINDOW_SIZE} bp *****"

  #will calc the number and density of SNPs in bins of size WINDOW_SIZE
  vcftools --gzvcf "${VCF_FILE}" \
    --SNPdensity "${WINDOW_SIZE}" \
    --out "snp_density_output_${WINDOW_SIZE}bp"

done

echo "Done - ${#WINDOW_SIZES[@]} window sizes written to ${OUTPUTDIR}"