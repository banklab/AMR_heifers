#!/bin/bash
#SBATCH --time=72:00:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=win_piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/5.25_windows_piawka_bigger_window/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/5.25_windows_piawka_bigger_window/error_%J.e
#SBATCH --partition=pibu_el8

#5.25_windows_piawka_bigger_window
set -euo pipefail

#make piawka scripts available in jobs; make gawk5 available
module load BCFtools/1.12-GCC-10.3.0
module load HTSlib/1.12-GCC-10.3.0 #error indicated need for bgzip and tabix which htslib should have
export PATH="/data/users/aikiror/researchProject/pipeline/tools/gawk5/bin:${PATH}"
export PATH="/data/users/aikiror/AMR/Code/tools/piawka:${PATH}" 

#directories
WORKDIR="/data/users/aikiror/AMR/Code/step2"
OUTPUT_DIR="${WORKDIR}/output/5.25_windows_piawka_bigger_window"
mkdir -p ${OUTPUT_DIR}

VCF_FILE="${WORKDIR}/files/core_w_length_bgzip.vcf.gz"
#/data/users/aikiror/AMR/Code/step2/output/5.15_alter_contig_names_bcftools/underscore_updates_sample_name_core_vcf.gz
# FAI_INDEX="${WORKDIR}/files/1527.fasta.fai"

cd "${OUTPUT_DIR}"

#generate tbi
#bcftools index -t ${VCF_FILE}

echo "[$(date)] Starting window generation..."

# piawka win --vcf ${VCF_FILE} \
#     --fai ${FAI_INDEX} \
#     --window-size 50000 \
#     --step 25000 > ${OUTPUT_DIR}/core_isolates_piawka.bed

# piawka win --vcf ${VCF_FILE} \
#     --lines 1000 > ${OUTPUT_DIR}/core_isolates_piawka.bed

piawka win --vcf ${VCF_FILE} \
    --window-size 150000 \
    --step 75000 > ${OUTPUT_DIR}/original_contig_names_core_isolates_piawka.bed

echo "[$(date)] Finishing window generation..."

status0=$?
echo "[$(date)]exit code: ${status0}"

#if [[ $status0 -eq 0 && $status4 -eq 0 ]]; then
if [[ $status0 -eq 0 ]]; then
    echo "[$(date)] Piawka finished successfully."
else
    echo "[$(date)] WARNING: Piawka exited with non-zero code(s): $status0 "
fi
