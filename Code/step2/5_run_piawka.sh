#!/bin/bash
#SBATCH --time=24:00:00
#SBATCH --mem=128gb
#SBATCH --cpus-per-task=12
#SBATCH --job-name=piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/5_run_piawka/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/5_run_piawka/error_%J.e
#SBATCH --partition=pibu_el8

set -euo pipefail

#make piawka scripts available in jobs; make gawk5 available
module load BCFtools/1.12-GCC-10.3.0
module load HTSlib/1.12-GCC-10.3.0 #error indicated need for bgzip and tabix which htslib should have
export PATH="/data/users/aikiror/researchProject/pipeline/tools/gawk5/bin:${PATH}"
export PATH="/data/users/aikiror/AMR/Code/tools/piawka/piawka:${PATH}" #- done when installing 

#directories
WORKDIR="/data/users/aikiror/AMR/Code/step2"
OUTPUT_DIR="${WORKDIR}/output/5_run_piawka"
mkdir -p ${OUTPUT_DIR}

GROUP_LIST="${WORKDIR}/piawka_metadata/piawka_isolate_list.txt"

#vcf file has changes in header and contig naming: core.vcf -> /, this.vcf -> _
VCF_FILE="${WORKDIR}/output/5.15_alter_contig_names_bcftools/underscore_updates_sample_name_core_vcf.gz"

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