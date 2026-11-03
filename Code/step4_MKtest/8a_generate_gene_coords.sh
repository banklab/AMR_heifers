#!/bin/bash
#SBATCH --time=0:15:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=extract_candidate_gene_MKado
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/8a_generate_gene_coords/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/8a_generate_gene_coords/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#/data/users/aikiror/AMR/Code/step4_MKtest/8a_generate_gene_coords.sh

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"

OUTDIR="${WORKDIR}/output/8a_generate_gene_coords"
mkdir -p "$OUTDIR"

GFF_1527="${PROJDIR}/Code/alt_step2_vcftools_fst/output/4a_generate_clean_gff_1527/1527_clean.gff"
LOCUS_TAGS="${PROJDIR}/Code/redo_altStep2_w_smaller_window_size/output/4c_filter_gff_hits_for_locus_tags/locus_tags/master_gene_list.txt"
OUT="${OUTDIR}/gene_coords.tsv"

echo -e "locus_tag\tCONTIG\tSTART\tEND\tSTRAND\tgene_symbol" > "$OUT"

while read -r tag; do
    awk -F'\t' -v tag="$tag" '
        $3 == "CDS" {
            n = split($9, attrs, ";")
            locus = ""; sym = "NA"
            for (i = 1; i <= n; i++) {
                eq = index(attrs[i], "=")
                key = substr(attrs[i], 1, eq - 1)
                val = substr(attrs[i], eq + 1)
                if (key == "locus_tag") locus = val
                if (key == "gene")      sym = val
            }
            if (locus == tag) {
                print locus "\t" $1 "\t" $4 "\t" $5 "\t" $7 "\t" sym
                exit
            }
        }
    ' "$GFF_1527" >> "$OUT"
done < "$LOCUS_TAGS"