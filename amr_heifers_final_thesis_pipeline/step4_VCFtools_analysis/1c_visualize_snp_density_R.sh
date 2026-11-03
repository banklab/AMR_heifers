#!/bin/bash
#SBATCH --job-name=visualize_snp_density
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G 
#SBATCH --time=0:15:00
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1c_visualize_snp_density_R/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/1c_visualize_snp_density_R/error_%J.e


#to run this script, submit it to the SLURM scheduler using the command: sbatch path/to/1a_run_initial_filtering_R.sh

set -euo pipefail

#project directory
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"

#analysis working directory
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"

#output directory
OUTPUTDIR="${WORKDIR}/output/1c_visualize_snp_density_R"
mkdir -p "${OUTPUTDIR}"
cd ${OUTPUTDIR}

SNP_DENSITY_DIR="${WORKDIR}/output/1b_snp_density"

#R script to run initial filtering of dataset
RSCRIPT="${PROJDIR}/R_scripts/step4a_plot_snp_density_across_window_sizes.R"

echo "========================================"
echo "Task ${SLURM_JOB_ID}"
echo "SNP density directory: ${SNP_DENSITY_DIR}"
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
    "${SNP_DENSITY_DIR}" 

echo "R script completed : $(date '+%Y-%m-%d %H:%M:%S')"
echo "check output directory for results: ${OUTPUTDIR}"
echo "check log files for any errors: output_${SLURM_JOB_ID}.o and error_${SLURM_JOB_ID}.e"