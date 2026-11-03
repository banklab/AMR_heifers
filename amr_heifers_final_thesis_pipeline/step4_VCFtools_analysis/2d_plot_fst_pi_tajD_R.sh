#!/bin/bash
#SBATCH --job-name=visualize_fst_pi_tajD
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G 
#SBATCH --time=0:20:00
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/2d_plot_fst_pi_tajD_R/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/2d_plot_fst_pi_tajD_R/error_%J.e

#this script runs an R script to visualize the results of the Fst, pi, and Tajima's D calculations across the genome, and identify candidate windows for further analysis.
#to run this script, submit it to the SLURM scheduler using the command: sbatch path/to/1a_run_initial_filtering_R.sh
set -euo pipefail

#project directory
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"

#analysis working directory
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"

#output directory
OUTPUTDIR="${WORKDIR}/output/2d_plot_fst_pi_tajD_R"
mkdir -p "${OUTPUTDIR}"
cd ${OUTPUTDIR}

WINDOW_SIZE=20000

PI_DIR="${WORKDIR}/output/2b_calc_pi/${WINDOW_SIZE}bp"
FST_DIR="${WORKDIR}/output/2a_calc_fst/${WINDOW_SIZE}bp"
TAJIMA_D_DIR="${WORKDIR}/output/2c_calc_tajD/${WINDOW_SIZE}bp"

#R script to run initial filtering of dataset
RSCRIPT="${PROJDIR}/R_scripts/step4b_processing_pi_fst_tajD_candidates.R"

echo "========================================"
echo "Task ${SLURM_JOB_ID}"
echo "Output directory: ${OUTPUTDIR}"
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
    "${WINDOW_SIZE}" \
    "${OUTPUTDIR}" \
    "${PI_DIR}" \
    "${FST_DIR}" \
    "${TAJIMA_D_DIR}"

echo "R script completed : $(date '+%Y-%m-%d %H:%M:%S')"
echo "check output directory for results: ${OUTPUTDIR}"
echo "check log files for any errors: output_${SLURM_JOB_ID}.o and error_${SLURM_JOB_ID}.e"