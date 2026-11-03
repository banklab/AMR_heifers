#!/bin/bash
#SBATCH --job-name=process_5kb
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G 
#SBATCH --time=0:20:00
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/4a_processing_5kb_R/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/4a_processing_5kb_R/error_%J.e

#/data/users/${USERS}/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/4a_processing_5kb_R.sh
#this script runs an R script to visualize the results of the Fst, pi, and Tajima's D calculations across the genome, and identify candidate windows for further analysis.
#to run this script, submit it to the SLURM scheduler using the command: sbatch path/to/1a_run_initial_filtering_R.sh
set -euo pipefail

#project directory
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"

#analysis working directory
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"

#output directory
OUTPUTDIR="${WORKDIR}/output/4a_processing_5kb_R"
mkdir -p "${OUTPUTDIR}"
cd ${OUTPUTDIR}

PARENT_WINDOW_SIZE=20000
CHILD_WINDOW_SIZE=5000

PARENT_OUTPUT_DIR="${WORKDIR}/output/2d_plot_fst_pi_tajD_R"

#child_window stats
PI_DIR="${WORKDIR}/output/2b_calc_pi/${CHILD_WINDOW_SIZE}bp"
FST_DIR="${WORKDIR}/output/2a_calc_fst/${CHILD_WINDOW_SIZE}bp"
TAJIMA_D_DIR="${WORKDIR}/output/2c_calc_tajD/${CHILD_WINDOW_SIZE}bp"

GFF_FILE="${WORKDIR}/output/1e_generate_clean_gff_1527/1527_clean.gff" 

SNP_SITES_FILE="${PROJDIR}/step3_variant_calling_and_annotation/output/3c_vcfEffOnePerLine/one_per_line_snpeff_variants_clean.tsv"

#R script to run initial filtering of dataset
RSCRIPT="${PROJDIR}/R_scripts/step4c_processing_5kb.R"

echo "========================================"
echo "Task ${SLURM_JOB_ID}"
echo "Parent: ${PARENT_WINDOW_SIZE}bp   Child: ${CHILD_WINDOW_SIZE}bp"
echo "Output under: ${PARENT_OUTPUT_DIR}"
echo "========================================"

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a
#skip any personal ~/.Rprofile, which can put an old library ahead of the module's
export R_PROFILE_USER=/dev/null

#set up by running 0a_setup.sh on a login node first, to install any R packages not provided by the R-bundle-CRAN module
export R_LIBS_USER="${HOME}/R/amr_analysis_library-foss-2021a"

echo "in directory: ${OUTPUTDIR}"
echo "Running R script: ${RSCRIPT}"
#run 
Rscript "${RSCRIPT}" \
    "${PARENT_WINDOW_SIZE}" \
    "${CHILD_WINDOW_SIZE}" \
    "${PARENT_OUTPUT_DIR}" \
    "${FST_DIR}" \
    "${PI_DIR}" \
    "${TAJIMA_D_DIR}" \
    "${GFF_FILE}" \
    "${SNP_SITES_FILE}" \
    "${OUTPUTDIR}"

echo "R script completed : $(date '+%Y-%m-%d %H:%M:%S')"
echo "check output directory for results: ${OUTPUTDIR}"
echo "check log files for any errors: output_${SLURM_JOB_ID}.o and error_${SLURM_JOB_ID}.e"