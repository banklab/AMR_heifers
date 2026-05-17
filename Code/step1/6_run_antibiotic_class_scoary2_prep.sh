#!/bin/bash
#SBATCH --job-name=scoary_prep
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G 
#SBATCH --time=1:00:00
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/6_run_antibiotic_class_scoary2_prep/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/6_run_antibiotic_class_scoary2_prep/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/6_run_antibiotic_class_scoary2_prep"
RSCRIPT="${WORKDIR}/Code/step1/6_antibiotic_class_scoary2_prep.R"
TRAITS="/data/users/aikiror/AMR/Code/step1/output/3_scoary2_prep/traits_individual_antibiotics.csv"
ANTIBIOTIC_TO_CLASS="${WORKDIR}/Code/files/antibiotic_and_class.csv"

mkdir -p $OUTPUTDIR

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a

#run 
Rscript "${RSCRIPT}" \
    "${TRAITS}" \
    "${OUTPUTDIR}" \
    "${ANTIBIOTIC_TO_CLASS}"
    