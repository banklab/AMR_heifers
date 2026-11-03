#!/bin/bash
#SBATCH --time=0:30:00
#SBATCH --mem=4G
#SBATCH --cpus-per-task=2
#SBATCH --job-name=scoary_prep
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/logFiles/1a_scoary_resistance_trait_files_prep/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/logFiles/1a_scoary_resistance_trait_files_prep/error_%J.e
#SBATCH --partition=pibu_el8


#this script prepares the trait files for scoary2 analysis, including resistance traits, methylation traits, threshold methylation traits, and antimicrobial class traits.
#run with: sbatch path/to/1a_scoary_resistance_trait_files_prep.sh

set -euo pipefail

#directories
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step2_mGWAS_w_scoary2"
INPUTDIR="${PROJDIR}/input"

#output directories for scoary2 trait files
OUTPUTDIR="${WORKDIR}/output/1a_scoary_resistance_trait_files_prep"

#one output subfolder per trait type, each R script writes into its own
RESISTANCE_OUTPUT_DIR="${OUTPUTDIR}/resistance"
METHYLATION_OUTPUT_DIR="${OUTPUTDIR}/methylation"
THRESHOLD_METHYLATION_OUTPUT_DIR="${OUTPUTDIR}/threshold_methylation"
ANTIMICROBIAL_CLASS_OUTPUT_DIR="${OUTPUTDIR}/antimicrobial_resistance"  
mkdir -p $OUTPUTDIR $RESISTANCE_OUTPUT_DIR $METHYLATION_OUTPUT_DIR $THRESHOLD_METHYLATION_OUTPUT_DIR $ANTIMICROBIAL_CLASS_OUTPUT_DIR

#zum_rechnen.csv is the file with the data of sequenced isolates, which is used to prepare the trait file for scoary2.
#copied into input/ so the pipeline has its own copy of every source file
DATA_OF_SEQUENCED_ISOLATES="/data/users/${USER}/AMR/Code/files/zum_rechnen.csv"
cp "${DATA_OF_SEQUENCED_ISOLATES}" "${INPUTDIR}/zum_rechnen.csv"


#load the R scripts for preparing trait files
#resistance traits: Resi_count > 0, Resi_count > 1, Multidrug > 0, plus per-antibiotic S/R
RESISTANCE_SCRIPT="${PROJDIR}/R_scripts/step2a_scoary2_resistance_files_prep.R"

#methylation traits, built from the same promoter file with two different cutoffs
METHYLATION_SCRIPT="${PROJDIR}/R_scripts/step2b_scoary2_methylation_files_prep.R"
THRESHOLD_METHYLATION_SCRIPT="${PROJDIR}/R_scripts/step2c_scoary2_threshold_methylation_files_prep.R"
METHYLATION_FILE="/data/users/${USER}/AMR/Code/files/all_promoter_amr_with_meta.txt"
#copy file to input directory
cp "${METHYLATION_FILE}" "${INPUTDIR}/all_promoter_amr_with_meta.txt"

#class-level traits, built from the per-antibiotic file the resistance script writes
ANTMICROBIAL_RESISTANCE_SCRIPT="${PROJDIR}/R_scripts/step2d_scoary2_antimicrobial_class_files_prep.R"
ANTIBIOTIC_TO_CLASS="/data/users/${USER}/AMR/Code/files/antibiotic_and_class.csv"
#copy file to input directory
cp "${ANTIBIOTIC_TO_CLASS}" "${INPUTDIR}/antibiotic_and_class.csv"

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a
#skip any personal ~/.Rprofile, which can put an old library ahead of the module's
export R_PROFILE_USER=/dev/null
#set up by running 0a_setup.sh on a login node first, to install any R packages not provided by the R-bundle-CRAN module
export R_LIBS_USER="${HOME}/R/amr_analysis_library-foss-2021a"

echo "resistance trait file preparation"
#resistance trait file preparation
#args: <output_dir> <dataset.csv>
Rscript "${RESISTANCE_SCRIPT}" \
    "${RESISTANCE_OUTPUT_DIR}" \
    "${INPUTDIR}/zum_rechnen.csv"
echo "done - resistance trait files written to ${OUTPUTDIR}/resistance"
echo "***********"

echo "methylation trait file preparation - 0 -> unmethylated, >0 -> methylated"
#methylation trait file preparation
#args: <output_dir> <promoter_methylation.txt>
Rscript "${METHYLATION_SCRIPT}" \
    "${METHYLATION_OUTPUT_DIR}" \
    "${INPUTDIR}/all_promoter_amr_with_meta.txt"
echo "done - methylation_traits.csv written to ${OUTPUTDIR}/methylation"
echo "***********"

echo "threshold methylation trait file preparation - 2 is the threshold for methylation, >=2 -> methylated, else unmethylated"
#threshold methylation trait file preparation
#args: <output_dir> <promoter_methylation.txt>
Rscript "${THRESHOLD_METHYLATION_SCRIPT}" \
    "${THRESHOLD_METHYLATION_OUTPUT_DIR}" \
    "${INPUTDIR}/all_promoter_amr_with_meta.txt"
echo "done - threshold_methylation_traits.csv written to ${OUTPUTDIR}/threshold_methylation"
echo "***********"

echo "antimicrobial class trait file preparation"
#antimicrobial resistance trait file preparation
#must run last: its input is the traits_individual_antibiotics.csv written above
#args: <traits.csv> <output_dir> <antibiotic_and_class.csv>
Rscript "${ANTMICROBIAL_RESISTANCE_SCRIPT}" \
    "${RESISTANCE_OUTPUT_DIR}/traits_individual_antibiotics.csv" \
    "${ANTIMICROBIAL_CLASS_OUTPUT_DIR}" \
    "${INPUTDIR}/antibiotic_and_class.csv"
echo "done - antimicrobial class trait files written to ${OUTPUTDIR}/antimicrobial_resistance"
