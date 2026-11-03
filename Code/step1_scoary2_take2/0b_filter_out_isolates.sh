#!/bin/bash
#SBATCH --job-name=filter_out
#SBATCH --partition=pibu_el8 
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G 
#SBATCH --time=0:15:00
#SBATCH --output=/data/users/aikiror/AMR/Code/step1_scoary2_take2/logFiles/0b_filter_out_isolates/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1_scoary2_take2/logFiles/0b_filter_out_isolates/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#/data/users/aikiror/AMR/Code/step1_scoary2_take2/0b_filter_out_isolates.sh

WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1_scoary2_take2/output/0b_filter_out_isolates_rm_1026_1336_1341_1527"

#prep files -> isolates as columns
GENE_PRESENCE_ABSENCE="/data/users/aikiror/AMR/Code/step1_scoary2_take2/output/0_explore_gene_presence_absence/gene_presence_absence_binary.csv"

#traits files -> isolates as rows
#resistance traits
RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_resistance.csv"

#multidrug resistance (3+) traits
MULTIDRUG_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_multidrug_resistance.csv"

#more than 1 drug resistance traits
MORE_THAN_1_DRUG_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_more_than_1drug_resistance.csv"

#individual antibiotic resistance traits
INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS="${WORKDIR}/Code/step1/output/3_scoary2_prep/traits_individual_antibiotics.csv"

#methylation traits
METHYLATION_TRAITS="${WORKDIR}/Code/step1/output/5_run_methyl_scoary2_prep/methylation_traits.csv"

MOTIF_METHYLATION_TRAITS="${WORKDIR}/Code/files/scoary2_methylation_traits.csv"

#antibiotic class traits
ANTIBIOTIC_CLASS_TRAITS="${WORKDIR}/Code/step1/output/6_run_antibiotic_class_scoary2_prep/traits_by_class_binary.csv"

mkdir -p $OUTPUTDIR
cd $OUTPUTDIR

# isolates to remove
ISOLATES_TO_REMOVE_A="1026"
ISOLATES_TO_REMOVE_B="1336"
ISOLATES_TO_REMOVE_C="1341"
ISOLATES_TO_REMOVE_D="1527"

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
    awk -F"${delim}" 'NR==1 || ($1 != "1026" && $1 != "1336" && $1 != "1341" && $1 != "1527")' \
        "${input}" > "${output}"
    echo "  $(wc -l < ${input}) → $(wc -l < ${output}) lines"
}

# ── filter columns: remove isolate columns 1026 and 1336 ─────────────────────
# for gene files where isolates are columns
filter_cols() {
    local input=$1
    local output=$2
    local delim=$3
    echo "Filtering columns: $(basename ${input})"

    # find column indices of 1026 and 1336 from header
    header=$(head -n 1 "${input}")
    # cols_to_keep=$(echo "${header}" | tr "${delim}" '\n' | \
    #     awk -v d="${delim}" '
    #     NR==1 { next }
    #     { col++ }
    #     $0 != "1026" && $0 != "1336" && $0 != "1341" && $0 != "1527" { printf "%s%d", (col>1 ? "," : ""), NR }
    #     ' | paste -sd',')

    # always keep column 1 (gene names) plus the non-target isolate columns
    cut -d"${delim}" -f1,$(
        echo "${header}" | tr "${delim}" '\n' | \
        awk 'NR==1 || ($0 != "1026" && $0 != "1336" && $0 != "1341" && $0 != "1527") { print NR }' | \
        tail -n +2 | paste -sd','
    ) "${input}" > "${output}"

    echo "  Done: $(head -n1 ${output} | tr ${delim} '\n' | wc -l) columns retained"
}

# ── run ───────────────────────────────────────────────────────────────────────
echo "=== Filtering trait files (rows) ==="
filter_rows ${RESISTANCE_TRAITS}   ${OUTPUTDIR}/traits_resistance.csv   ","
filter_rows ${MULTIDRUG_RESISTANCE_TRAITS}          ${OUTPUTDIR}/traits_multidrug_resistance.csv           ","
filter_rows ${MORE_THAN_1_DRUG_RESISTANCE_TRAITS}   ${OUTPUTDIR}/traits_more_than_1drug_resistance.csv   ","
filter_rows ${INDIVIDUAL_ANTIBIOTIC_RESISTANCE_TRAITS}   ${OUTPUTDIR}/traits_individual_antibiotics.csv   ","
filter_rows ${METHYLATION_TRAITS}   ${OUTPUTDIR}/methylation_traits.csv   ","
filter_rows ${ANTIBIOTIC_CLASS_TRAITS}   ${OUTPUTDIR}/traits_by_antibiotic_class_binary.csv   ","
filter_rows ${MOTIF_METHYLATION_TRAITS}   ${OUTPUTDIR}/motif_methylation_traits.csv   ","


echo ""
echo "=== Filtering gene files (columns) ==="
filter_cols ${GENE_PRESENCE_ABSENCE}   ${OUTPUTDIR}/gene_presence_absence_binary.csv          ","

echo ""
echo "=== Sanity check ==="
for f in ${OUTPUTDIR}/*; do
    echo "  $(basename ${f}): $(wc -l < ${f}) lines, $(head -n1 ${f} | tr ',' '\n' | wc -l) fields"
done

echo "Done."
