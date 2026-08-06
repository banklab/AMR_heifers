#!/bin/bash
#SBATCH --time=32:00:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=64
#SBATCH --job-name=piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/6_piawka_calc_w_piawka_win_bedfile_bigger_64/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/6_piawka_calc_w_piawka_win_bedfile_bigger_64/error_%J.e
#SBATCH --partition=pibu_el8

#adapted from 5_run_piawka but with bedfiles from piawka_win

set -euo pipefail

#make piawka scripts available in jobs; make gawk5 available
module load BCFtools/1.12-GCC-10.3.0
module load HTSlib/1.12-GCC-10.3.0 #error indicated need for bgzip and tabix which htslib should have
export PATH="/data/users/aikiror/researchProject/pipeline/tools/gawk5/bin:${PATH}"
export PATH="/data/users/aikiror/AMR/Code/tools/piawka:${PATH}"

#directories
WORKDIR="/data/users/aikiror/AMR/Code/step2"
OUTPUT_DIR="${WORKDIR}/output/6_piawka_calc_w_piawka_win_bedfile_bigger_64"
mkdir -p ${OUTPUT_DIR}

#set up temporary dir instead of scratch default; so that intermediate output
TMPDIR="${OUTPUT_DIR}/tmp"
mkdir -p ${TMPDIR}
export TMPDIR

GROUP_LIST="${WORKDIR}/piawka_metadata/piawka_isolate_list.txt"

#vcf file has changes in header and contig naming: core.vcf -> /, this.vcf -> _
# VCF_FILE="${WORKDIR}/files/core_w_length_bgzip.vcf.gz"
# BEDFILE="${WORKDIR}/output/5.25_windows_piawka_alt/original_contig_names_core_isolates_piawka.bed"
#hangs at job 64 - so probably the 64th window

#trying with altered vcf with _ names instead
VCF_FILE="/data/users/aikiror/AMR/Code/step2/files/core_w_length_bgzip.vcf.gz"
BEDFILE="/data/users/aikiror/AMR/Code/step2/output/5.25_windows_piawka_bigger_window/original_contig_names_core_isolates_piawka.bed"
#next try with different window sizes bc somethings going on in that window

cd "${OUTPUT_DIR}"

echo "[$(date)] Starting analysis..."

piawka calc --vcf ${VCF_FILE} \
    --bed ${BEDFILE} \
    --groups ${GROUP_LIST} \
    --stats fst \
    -j 64 > ${OUTPUT_DIR}/piawka_isolates_64.tsv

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