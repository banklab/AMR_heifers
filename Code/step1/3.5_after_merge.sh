#!/bin/bash
#SBATCH --time=2:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=merge_files
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1/logFiles/3.5_after_merge/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1/logFiles/3.5_after_merge/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#3.5_after_merge

#dir
WORKDIR="/data/users/aikiror/AMR"
CARD_FILES="${WORKDIR}/Code/files/annot_of_all_genes_per_heifer_using_Bakta_from_abricate"
OUTPUTDIR="${WORKDIR}/Code/step1/output/3.5_generate_alt_gene_count_for_scoary2"
CARD_LIST="${OUTPUTDIR}/card_files_list.txt"
mkdir -p "${OUTPUTDIR}"

PER_ISOLATE="${OUTPUTDIR}/per_isolate"
COMBINED="${OUTPUTDIR}/combined"
mkdir -p "${COMBINED}"


#combine gene info
#take header from first file, then append unique gene rows from all files
echo "Merging gene_info files..."
head -1 $(ls ${PER_ISOLATE}/*_gene_info.tsv | head -1) > ${COMBINED}/merged_gene_info.tsv

#f = file
for f in ${PER_ISOLATE}/*_gene_info.tsv; do
    #skip header line of each file, append unique rows
    tail -n +2 "$f" #starting from line 2 = skipping the header line
done | sort -u >> ${COMBINED}/merged_gene_info.tsv
echo "Written: merged_gene_info.tsv"

#combine gene_count ---
#get all unique gene names across all isolates
echo "Merging gene_count files..."

# collect all gene names into a sorted unique list
for f in ${PER_ISOLATE}/*_gene_count.tsv; do
    tail -n +2 "$f" | cut -f1 #starting from line 2 = skipping the header line
done | sort -u > ${COMBINED}/all_genes.txt #sort for unique

# build header from gene names in the list files
header="Gene"
for f in ${PER_ISOLATE}/*_gene_count.tsv; do
    isolate=$(basename "$f" _gene_count.tsv)
    header="$header\t$isolate"
done
echo -e "$header" > ${COMBINED}/merged_gene_count.tsv

# for each gene, collect count from each isolate (0 if absent)
while read gene; do
    row="$gene"
    for f in ${PER_ISOLATE}/*_gene_count.tsv; do
        # look up count for this gene in this isolate file, default to 0
        count=$(awk -F'\t' -v g="$gene" 'NR>1 && $1==g {print $2; exit}' "$f")
        row="$row\t${count:-0}"
    done
    echo -e "$row" >> ${COMBINED}/merged_gene_count.tsv
done < ${COMBINED}/all_genes.txt

echo "Written: merged_gene_count.tsv"
echo "Done."
