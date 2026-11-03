#!/bin/bash
#SBATCH --job-name=variant_effect_candidate_windows
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G 
#SBATCH --time=0:20:00
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step5_process_annotation_output/logFiles/1a_filter_snpEff_variant_effect_R/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step5_process_annotation_output/logFiles/1a_filter_snpEff_variant_effect_R/error_%J.e

#this script runs the R script that compares variant effect categories inside the
#20 kb candidate windows against a genome-wide background for the same isolates
#to run this script: sbatch path/to/1a_filter_snpEff_variant_effect_R.sh
set -euo pipefail

#project directory
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"

#analysis working directory
WORKDIR="${PROJDIR}/step5_process_annotation_output"

#output directory
OUTPUTDIR="${WORKDIR}/output/1a_filter_snpEff_variant_effect_R"
mkdir -p "${OUTPUTDIR}"
cd ${OUTPUTDIR}

#path to annotated vcf
ANNOTATED_VCF="${PROJDIR}/step3_variant_calling_and_annotation/output/3a_snpEff/core_annotated.vcf"

#path to list of isolates per population 
#sample list per group
POP_FOLDER_strains_gene_sus="${PROJDIR}/step4_VCFtools_analysis/metadata_VCF_list/strains_gene_sus_list"

#20KB CANDIDATE DIR
#2d output ROOT - the R script appends candidate_windows_<label>/txt_candidate_windows_1based
#itself and loops over both candidate sets, so do not point at a single set here
PARENT_OUTPUT_DIR="${PROJDIR}/step4_VCFtools_analysis/output/2d_plot_fst_pi_tajD_R"

#R script to run initial filtering of dataset
RSCRIPT="${PROJDIR}/R_scripts/step5a_variant_effect_candidate_windows.R"

echo "========================================"
echo "Task ${SLURM_JOB_ID}"
echo "VCF: ${ANNOTATED_VCF}"
echo "Candidate windows: ${PARENT_OUTPUT_DIR}"
echo "Output directory:  ${OUTPUTDIR}"
echo "========================================"

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a
#skip any personal ~/.Rprofile, which can put an old library ahead of the module's
export R_PROFILE_USER=/dev/null

#set up by running 0a_setup.sh on a login node first, to install any R packages not provided by the R-bundle-CRAN module
export R_LIBS_USER="${HOME}/R/amr_analysis_library-foss-2021a"

echo "Running R script: ${RSCRIPT}"
#run 
Rscript "${RSCRIPT}" \
    "${ANNOTATED_VCF}" \
    "${POP_FOLDER_strains_gene_sus}" \
    "${PARENT_OUTPUT_DIR}" \
    "${OUTPUTDIR}" 

echo "R script completed : $(date '+%Y-%m-%d %H:%M:%S')"
echo "check output directory for results: ${OUTPUTDIR}"
echo "check log files for any errors: output_${SLURM_JOB_ID}.o and error_${SLURM_JOB_ID}.e"