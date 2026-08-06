#!/bin/bash
#SBATCH --time=4:00:00
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --job-name=win_piawka
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/snps_per_window_bigger/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/snps_per_window_bigger/error_%J.e
#SBATCH --partition=pibu_el8

#snps_per_window_bigger

CONTAINER="/containers/apptainer/bedtools_2.31.1.sif"
BEDFILE="/data/users/aikiror/AMR/Code/step2/output/5.25_windows_piawka_bigger_window/original_contig_names_core_isolates_piawka.bed"
VCF_FILE="/data/users/aikiror/AMR/Code/step2/files/core_w_length_bgzip.vcf.gz"
OUTPUT_DIR="/data/users/aikiror/AMR/Code/step2/output/snps_per_window_bigger"

mkdir -p ${OUTPUT_DIR}

#change dir to outputdir
cd ${OUTPUT_DIR}

apptainer exec --bind /data/ ${CONTAINER} bedtools intersect -a ${BEDFILE} -b ${VCF_FILE} -c > snps_per_window.bed
apptainer exec --bind /data/ ${CONTAINER} bedtools coverage -a ${BEDFILE} -b ${VCF_FILE} > coverage_output.bed



