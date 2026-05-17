#!/bin/bash
#SBATCH --job-name=scoary_prep
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G 
#SBATCH --time=1:00:00
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/5_run_methyl_scoary2_prep/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/5_run_methyl_scoary2_prep/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/5_run_methyl_scoary2_prep"
RSCRIPT="${WORKDIR}/Code/step1/5_methyl_scoary2_prep.R"
METHYLATION_FILE="/data/users/aikiror/AMR/Code/files/all_promoter_amr_with_meta.txt"

mkdir -p $OUTPUTDIR
cd $OUTPUTDIR

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a

#run 
Rscript "${RSCRIPT}" \
    "${METHYLATION_FILE}" 


    