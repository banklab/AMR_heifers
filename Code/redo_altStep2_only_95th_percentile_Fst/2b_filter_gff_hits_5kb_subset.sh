#!/bin/bash
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --time=0:30:00
#SBATCH --job-name=bedtools_intersect
#SBATCH --output=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/4b_filter_gff_hits_5kb_subset/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size/logFiles/4b_filter_gff_hits_5kb_subset/error_%J.e
#SBATCH --partition=pibu_el8

#Code/redo_altStep2_w_smaller_window_size/4b_filter_gff_hits_5kb_subset
WORKDIR="/data/users/aikiror/AMR/Code/redo_altStep2_w_smaller_window_size"
OUTDIR="${WORKDIR}/output/4a_bedtools_intersect_5kb_subset"
OUTPUT_DIR="${WORKDIR}/output/4b_filter_gff_hits_5kb_subset_w_locus_tag"
GENE_OUTPUT_DIR="${OUTPUT_DIR}/genes"

mkdir -p "$OUTPUT_DIR"
mkdir -p "$GENE_OUTPUT_DIR"

for f in "${OUTDIR}"/candidate_*_gff_hits.tsv; do
  [ -s "$f" ] || continue

  comp=$(basename "$f" _gff_hits.tsv)
  comp=${comp#candidate_}

  outfile="${OUTPUT_DIR}/candidate_${comp}_gene_table.tsv"
  gene_out_file="${GENE_OUTPUT_DIR}/candidate_${comp}.txt"

  awk -F'\t' 'BEGIN {
    OFS="\t"
    print "contig","window_start","window_end","feature","gene_start","gene_end","gene","locus_tag","uniprot","cog","product"
  }
  {
    contig      = $1
    win_start   = $2
    win_end     = $3
    feature     = $6
    gene_start  = $7
    gene_end    = $8
    attr_string = $12

    gene = "NA"; locus_tag = "NA"; uniprot = "NA"; cog = "NA"; product = "NA"

    n = split(attr_string, a, ";")
    for (i = 1; i <= n; i++) {
      eq = index(a[i], "=")
      if (eq > 0) {
        key = substr(a[i], 1, eq - 1)
        val = substr(a[i], eq + 1)

        if (key == "gene")      gene      = val
        if (key == "locus_tag") locus_tag = val
        if (key == "product")   product   = val

        if (key == "inference" && val ~ /UniProtKB:/) {
          pos = index(val, "UniProtKB:")
          uniprot = substr(val, pos + length("UniProtKB:"))
        }

        if (key == "db_xref" && val ~ /^COG:/) {
          split(val, c, ":")
          cog = c[2]
        }
      }
    }

    print contig, win_start, win_end, feature, gene_start, gene_end, gene, locus_tag, uniprot, cog, product
  }' "$f" > "$outfile"

  echo "${comp}: wrote $(wc -l < "$outfile") lines to $(basename "$outfile")"

  tail -n +2 "$outfile" | cut -f7 | grep -v '^NA$' > "$gene_out_file"

  echo "${comp}: filtering for NAs, wrote $(wc -l < "$gene_out_file") genes to $(basename "$gene_out_file")"

done
