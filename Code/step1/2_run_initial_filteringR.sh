#!/bin/bash
#SBATCH --job-name=initialFiltering
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G 
#SBATCH --time=3:00:00
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/2_run_initial_filteringR/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/2_run_initial_filteringR/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/2_inital_filtering"
AMR_COW_DF="${WORKDIR}/Code/files/Querverweis.csv"
RSCRIPT="${WORKDIR}/Code/step1/2_inital_filtering.R"

mkdir -p $OUTPUTDIR

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a

#run 
Rscript "${RSCRIPT}" \
    "${OUTPUTDIR}" \
    "${AMR_COW_DF}" \
    