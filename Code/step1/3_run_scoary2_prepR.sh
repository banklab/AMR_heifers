#!/bin/bash
#SBATCH --job-name=scoary_prep
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G 
#SBATCH --time=1:00:00
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/3_scoary2_prep/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/3_scoary2_prep/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/3_scoary2_prep"
ZUM_RECHNEN="${WORKDIR}/Code/files/zum_rechnen.csv"
RSCRIPT="${WORKDIR}/Code/step1/3_scoary2_prep.R"

mkdir -p $OUTPUTDIR

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a

#run 
Rscript "${RSCRIPT}" \
    "${OUTPUTDIR}" \
    "${ZUM_RECHNEN}" \