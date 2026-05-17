#!/bin/bash
#SBATCH --job-name=scoary_prep
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G 
#SBATCH --time=1:00:00
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/5.75_alt_methyl_scoary2_prep/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/5.75_alt_methyl_scoary2_prep/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


#alternative methylation traits.csv >= 2 methylated sites => methylated; lower than two => unmethylated
#methylation is not clear cut between un and methylated. there is partial methylation that is determined by a threshold. 
#here partial is being defined by 2; un = below 2, fully methylated = 2 and above
WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/5.75_alt_methyl_scoary2_prep"
RSCRIPT="${WORKDIR}/Code/step1/5.75_alt_methyl_scoary2_prep.R"
METHYLATION_FILE="/data/users/aikiror/AMR/Code/files/all_promoter_amr_with_meta.txt"

mkdir -p $OUTPUTDIR
cd $OUTPUTDIR

#load R module - packages used in Rscript should be available on CRAN
module load R-bundle-CRAN/2023.11-foss-2021a

#run 
Rscript "${RSCRIPT}" \
    "${METHYLATION_FILE}" 
