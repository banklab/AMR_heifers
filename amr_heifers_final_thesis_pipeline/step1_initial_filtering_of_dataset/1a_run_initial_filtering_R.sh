#!/bin/bash
#SBATCH --job-name=initialFiltering
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G 
#SBATCH --time=0:15:00
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step1_initial_filtering_of_dataset/logFiles/1a_run_initial_filtering_R/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step1_initial_filtering_of_dataset/logFiles/1a_run_initial_filtering_R/error_%J.e
#SBATCH --mail-type=begin,end,fail

#This script runs the initial filtering of the dataset using an R script.
#calculate prevalence of resistance, plot turnover, and count resistance combinations.
#change path of log files in the sbatch command if you want to save them in a different location.
#change partition if relevant for your SLURM setup.

#to run this script, submit it to the SLURM scheduler using the command: sbatch path/to/1a_run_initial_filtering_R.sh

set -euo pipefail

#project directory
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"

#inputdir
INPUTDIR="${PROJDIR}/input"

#analysis working directory
WORKDIR="${PROJDIR}/step1_initial_filtering_of_dataset"

#output directory
OUTPUTDIR="${WORKDIR}/output"
#dir will be created in R script 

#dataset in .csv format from excel sheet
AMR_COW_DATASET="${INPUTDIR}/Querverweis.csv"

#copy file to input directory
#cp "${AMR_COW_DATASET}" "${INPUTDIR}/Querverweis.csv"

#R script to run initial filtering of dataset
RSCRIPT="${PROJDIR}/R_scripts/step1_prevalence_initial_filtering.R"

echo "========================================"
echo "Task ${SLURM_JOB_ID}"
echo "Dataset: ${AMR_COW_DATASET}"
echo "Output directory: ${OUTPUTDIR}"
echo "========================================"

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a
#skip any personal ~/.Rprofile, which can put an old library ahead of the module's
export R_PROFILE_USER=/dev/null

#set up by running 0a_setup.sh on a login node first, to install any R packages not provided by the R-bundle-CRAN module
export R_LIBS_USER="${HOME}/R/amr_analysis_library-foss-2021a"

cd "${WORKDIR}"
echo "in directory: ${WORKDIR}"
echo "Running R script: ${RSCRIPT}"
#run 
Rscript "${RSCRIPT}" \
    "${OUTPUTDIR}" \
    "${AMR_COW_DATASET}" 

echo "R script completed : $(date '+%Y-%m-%d %H:%M:%S')"
echo "check output directory for results: ${OUTPUTDIR}"
echo "check log files for any errors: output_${SLURM_JOB_ID}.o and error_${SLURM_JOB_ID}.e"