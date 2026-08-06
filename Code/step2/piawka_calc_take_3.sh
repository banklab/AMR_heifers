#!/bin/bash
#SBATCH --time=72:00:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=128
#SBATCH --job-name=piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/piawka_calc_take_3/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/piawka_calc_take_3/error_%J.e
#SBATCH --partition=pibu_el8
#SBATCH --mail-type=begin,end,fail

echo "[$(date)] Starting piawka calc"
#make run fail if something wrong with the file paths and stuff
set -euo pipefail

# module load BCFtools/1.12-GCC-10.3.0
#only testing with HTSlib for the moment
module load HTSlib/1.12-GCC-10.3.0 #error indicated need for bgzip and tabix which htslib should have

#make piawka scripts available in jobs; make gawk5 available
export PATH="/data/users/aikiror/researchProject/pipeline/tools/gawk5/bin:${PATH}"
export PATH="/data/users/aikiror/AMR/Code/tools/piawka:${PATH}"

#directories
WORKDIR="/data/users/aikiror/AMR/Code/step2"
OUTPUT_DIR="${WORKDIR}/output/piawka_calc_take_3"

mkdir -p ${OUTPUT_DIR}

#set up temporary dir instead of scratch default; so that intermediate output can be viewed and stuff
TMPDIR="${OUTPUT_DIR}/tmp"
mkdir -p ${TMPDIR}
export TMPDIR #make the tmpdir available

VCF_FILE="${WORKDIR}/files/core_w_length_bgzip.vcf.gz"
BEDFILE="${WORKDIR}/output/5.25_windows_piawka_bigger_window/original_contig_names_core_isolates_piawka.bed"
GROUP_LIST="${WORKDIR}/piawka_metadata/group_list_clean.txt"

echo "VCF: ${VCF_FILE}"
echo "BEDFILE: ${BEDFILE}"
echo "GROUP LIST: ${GROUP_LIST}"
echo "contents of group list:"
cat ${GROUP_LIST}

echo "running piawka command"

piawka calc --vcf ${VCF_FILE} \
    --bed ${BEDFILE} \
    --groups ${GROUP_LIST} \
    --stats fst \
    -j 128 > ${OUTPUT_DIR}/piawka_isolates.tsv

echo "[$(date)] : done"