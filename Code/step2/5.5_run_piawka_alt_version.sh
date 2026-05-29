#!/bin/bash
#SBATCH --time=24:00:00
#SBATCH --mem=128gb
#SBATCH --cpus-per-task=12
#SBATCH --job-name=piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/5.5_run_piawka_alt_version/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/5.5_run_piawka_alt_version/error_%J.e
#SBATCH --partition=pibu_el8

#5.5_run_piawka_alt_version

set -euo pipefail

#make piawka scripts available in jobs; make gawk5 available
module load BCFtools/1.12-GCC-10.3.0
module load HTSlib/1.12-GCC-10.3.0 #error indicated need for bgzip and tabix which htslib should have
export PATH="/data/users/aikiror/researchProject/pipeline/tools/gawk5/bin:${PATH}"
export PATH="/data/users/aikiror/researchProject/pipeline/tools/piawka/scripts:${PATH}" #- done when installing 


#directories
WORKDIR="/data/users/aikiror/AMR/Code/step2"
OUTPUT_DIR="${WORKDIR}/output/5.5_run_piawka_alt_version"
mkdir -p ${OUTPUT_DIR}

GROUP_LIST="${WORKDIR}/piawka_metadata/piawka_isolate_list.txt"

VCF_FILE="${WORKDIR}/output/3.85_snippy_run_generated_script/core_bgzip.vcf.gz"

cd "${OUTPUT_DIR}"

echo "[$(date)] Starting analysis..."

piawka calc --vcf ${VCF_FILE} \
    --groups ${GROUP_LIST} \
    --stats fst \
    -j 8 > ${OUTPUT_DIR}/piawka_isolates.tsv

#divide to compute pairwise

echo "[$(date)] Finishing analysis..."

status0=$?
echo "[$(date)]exit code: ${status0}"

#if [[ $status0 -eq 0 && $status4 -eq 0 ]]; then
if [[ $status0 -eq 0 ]]; then
    echo "[$(date)] Piawka finished successfully."
else
    echo "[$(date)] WARNING: Piawka exited with non-zero code(s): $status0 "
fi

#calc piawka for 0fold - calculate average stats = this will correspond to a line.
#extract piawka for geneic regions - plot that (boxplot)
#if geneic regions above line(avg for genome) - significant