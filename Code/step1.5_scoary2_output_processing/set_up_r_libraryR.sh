#!/bin/bash
#SBATCH --time=0:10:00
#SBATCH --mem=4G
#SBATCH --cpus-per-task=2
#SBATCH --job-name=setup
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/set_up_r_libraryR/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/set_up_r_libraryR/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


WORKDIR="/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing"
RSCRIPT="${WORKDIR}/set_up_r_library.R"

cd ${WORKDIR}

module load R-bundle-CRAN/2023.11-foss-2021a

Rscript ${RSCRIPT}