#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=2
#SBATCH --job-name=snp_density
#SBATCH --output=/data/users/aikiror/AMR/Code/step6_ST10_eval/logFiles/5a_snp_density/output_%A_%a.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step6_ST10_eval/logFiles/5a_snp_density/error_%A_%a.e
#SBATCH --partition=pibu_el8
#SBATCH --array=1-8

#5a_snp_density per window -> array job to run for different window sizes; change --array=1-8 above to match the number of window sizes you want to run

#/data/users/aikiror/AMR/Code/step6_ST10_eval/5a_snp_density.sh

#directories
PROJDIR="/data/users/aikiror/AMR/Code"
WORKDIR="/data/users/aikiror/AMR/Code/step6_ST10_eval"

#Output dirs
OUTPUT_DIR="${WORKDIR}/output/5a_snp_density"
OUTPUT_1527_as_ref="${OUTPUT_DIR}/1527_as_ref"
OUTPUT_1529_as_ref="${OUTPUT_DIR}/1529_as_ref"

#bgzipped VCF files
DIPLOID_VCF_1527_as_ref="${WORKDIR}/output/2a_convert_haploid_to_diploid/1527_as_ref/ST10_core_diploid_w_1527_as_ref.vcf.gz"
DIPLOID_VCF_1529_as_ref="${WORKDIR}/output/2a_convert_haploid_to_diploid/1529_as_ref/ST10_core_diploid_w_1529_as_ref.vcf.gz"

mkdir -p ${OUTPUT_DIR} ${OUTPUT_1527_as_ref} ${OUTPUT_1529_as_ref}

WINDOW_LIST="${WORKDIR}/files/window_sizes.txt"
WINDOW_SIZE=$(sed -n "${SLURM_ARRAY_TASK_ID}p" ${WINDOW_LIST})

echo "Array task ${SLURM_ARRAY_TASK_ID}: window size ${WINDOW_SIZE}"

module load VCFtools/0.1.16-GCC-10.3.0

#1527 as reference
#change dir to outputdir
cd ${OUTPUT_1527_as_ref}

#will calc the number and density of SNPs in bins of size WINDOW_SIZE
vcftools --gzvcf ${DIPLOID_VCF_1527_as_ref} \
  --SNPdensity ${WINDOW_SIZE} \
  --out snp_density_output_${WINDOW_SIZE}bp_1527_as_ref


#1529 as reference
#change dir to outputdir
cd ${OUTPUT_1529_as_ref}

#will calc the number and density of SNPs in bins of size WINDOW_SIZE
vcftools --gzvcf ${DIPLOID_VCF_1529_as_ref} \
  --SNPdensity ${WINDOW_SIZE} \
  --out snp_density_output_${WINDOW_SIZE}bp_1529_as_ref