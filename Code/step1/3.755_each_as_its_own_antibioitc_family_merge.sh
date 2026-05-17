#!/bin/bash
#SBATCH --time=2:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=filter_file
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/3.755_each_as_its_own_antibioitc_family_merge/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/3.755_each_as_its_own_antibioitc_family_merge/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#3.755_each_as_its_own_antibioitc_family_merge

#merge_traits.sh
#run after array job completes to build merged traits.csv
#isolates as rows, individual resistance families as columns, presence/absence as values

#dir
WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step1/output/3.75_antibiotic_family_traits"
PER_ISOLATE="${OUTPUTDIR}/per_isolate"
COMBINED="${OUTPUTDIR}/individual_antibiotic_combined"
mkdir -p ${COMBINED}

#collect all unique individual resistance families across all isolates
#each per-isolate resistance_classes.txt contains semicolon-separated classes per line
#split on semicolon to get individual families, then sort and deduplicate
echo "Collecting all resistance families..."
for f in ${PER_ISOLATE}/*_resistance_classes.txt; do
    #replace semicolons with newlines to split combined resistance strings into individual families
    tr ';' '\n' < "$f"
done | sort -u > ${COMBINED}/all_resistance_families.txt

echo "Found resistance families:"
cat ${COMBINED}/all_resistance_families.txt

#build header row: Trait as first column, then one column per resistance family
header="Trait"
while read family; do
    header="$header\t$family"
done < ${COMBINED}/all_resistance_families.txt
echo -e "$header" > ${COMBINED}/traits.csv

#for each isolate, check presence/absence of each individual resistance family
for f in ${PER_ISOLATE}/*_resistance_classes.txt; do

    #get isolate name by stripping path and suffix
    ISOLATE=`basename ${f} _resistance_classes.txt`

    #start row with isolate name
    row="$ISOLATE"

    #expand semicolon-separated strings into one family per line for this isolate
    tr ';' '\n' < "$f" | sort -u > /tmp/${ISOLATE}_families.txt

    #for each resistance family, check if it appears in this isolate's expanded list
    while read family; do
        if grep -qx "$family" /tmp/${ISOLATE}_families.txt; then
            #resistance family present
            row="$row\t1"
        else
            #resistance family absent
            row="$row\t0"
        fi
    done < ${COMBINED}/all_resistance_families.txt

    echo -e "$row" >> ${COMBINED}/traits.csv

    #cleanup temp file for this isolate
    rm /tmp/${ISOLATE}_families.txt
done

echo "Written: traits.csv"
echo "Done."