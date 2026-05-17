#!/bin/bash
#SBATCH --job-name=filter_out
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=1
#SBATCH --mem=8G 
#SBATCH --time=1:00:00
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/5.77_filter_methylation_traits/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/5.77_filter_methylation_traits/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#5.77_filter_methylation_traits
#filters farm B: 1026, 1336 -> AMP-SMN-CHL out

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/5.77_filter_methylation_traits"

#methylation traits
METHYLATION_TRAITS="${WORKDIR}/Code/step1/output/5.75_alt_methyl_scoary2_prep/methylation_traits.csv"

mkdir -p $OUTPUTDIR
cd $OUTPUTDIR

# isolates to remove
ISOLATES_TO_REMOVE_A="1026"
ISOLATES_TO_REMOVE_B="1336"

echo "Output directory: ${OUTPUTDIR}"

#filter traits files -> isolates are rows
# traits files have isolates as rows, first column = Projektnummern
# ── filter rows: remove isolates 1026 and 1336 from CSV trait files ───────────
# keeps header, removes any row where first field matches 1026 or 1336
filter_rows() {
    local input=$1
    local output=$2
    local delim=$3
    echo "Filtering rows: $(basename ${input})"
    awk -F"${delim}" 'NR==1 || ($1 != "1026" && $1 != "1336")' \
        "${input}" > "${output}"
    echo "  $(wc -l < ${input}) → $(wc -l < ${output}) lines"
}

filter_rows ${METHYLATION_TRAITS}   ${OUTPUTDIR}/filtered_methylation_traits.csv   ","


echo "Done."