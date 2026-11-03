#!/bin/bash
#SBATCH --time=0:15:00
#SBATCH --mem=4G
#SBATCH --cpus-per-task=2
#SBATCH --job-name=pull_scoary2
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/logFiles/0a_set_up_scoary2/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step2_mGWAS_w_scoary2/logFiles/0a_set_up_scoary2/error_%J.e
#SBATCH --partition=pibu_el8


#this script pulls the scoary2 tool from docker or github, and saves it in the tools directory of the pipeline.
#run with: sbatch path/to/0a_set_up_scoary2.sh

set -euo pipefail

PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step2_mGWAS_w_scoary2"

TOOLDIR="${PROJDIR}/tools"
mkdir -p "${TOOLDIR}"

#change dir to tooldir
cd "${TOOLDIR}"

#if tool already there, dont rerun
if [ ! -f "$TOOLDIR/scoary-2.sif" ]; then
    apptainer pull "$TOOLDIR/scoary-2.sif" docker://troder/scoary-2
fi
