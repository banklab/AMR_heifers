#!/bin/bash
#SBATCH --time=2:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=filter_file
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/3.75_merge_antibiotic_family_traits/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/3.75_merge_antibiotic_family_traits/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#3.75_merge_antibiotic_family_traits

#merge_traits.sh
#run after array job completes to build merged traits.csv
#isolates as rows, resistance classes as columns, presence/absence as values

#dir
WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/3.75_antibiotic_family_traits"
PER_ISOLATE="${OUTPUTDIR}/per_isolate"
COMBINED="${OUTPUTDIR}/combined"
mkdir -p ${COMBINED}

#collect all unique resistance classes across all isolates
#each per-isolate resistance_classes.txt contains one class per line
echo "Collecting all resistance classes..."
for f in ${PER_ISOLATE}/*_resistance_classes.txt; do
    cat "$f"
done | sort -u > ${COMBINED}/all_resistance_classes.txt

echo "Found resistance classes:"
cat ${COMBINED}/all_resistance_classes.txt

#build header row: isolate as first column, then one column per resistance class
header="Isolate"
while read resistance_class; do
    header="$header\t$resistance_class"
done < ${COMBINED}/all_resistance_classes.txt
echo -e "$header" > ${COMBINED}/antibioitic_family_traits.csv

#for each isolate, check presence/absence of each resistance class
for f in ${PER_ISOLATE}/*_resistance_classes.txt; do

    #get isolate name by stripping path and suffix
    ISOLATE=`basename ${f} _resistance_classes.txt`

    #start row with isolate name
    row="$ISOLATE"

    #for each resistance class, check if it appears in this isolate's list
    while read resistance_class; do
        if grep -qx "$resistance_class" "$f"; then
            #resistance class present
            row="$row\t1"
        else
            #resistance class absent
            row="$row\t0"
        fi
    done < ${COMBINED}/all_resistance_classes.txt

    echo -e "$row" >> ${COMBINED}/antibioitic_family_traits.csv
done

echo "Written: antibioitic_family_traits.csv"
echo "Done."