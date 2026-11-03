#!/bin/bash
#SBATCH --mem=4gb
#SBATCH --cpus-per-task=2
#SBATCH --time=0:15:00
#SBATCH --job-name=bedtools_intersect
#SBATCH --output=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/3b_filter_gff_hits_w_locus_tag_and_gene_names/output_%J.o
#SBATCH --error=/data/users/%u/AMR/amr_heifers_final_thesis_pipeline/step4_VCFtools_analysis/logFiles/3b_filter_gff_hits_w_locus_tag_and_gene_names/error_%J.e
#SBATCH --partition=pibu_el8

#filters gff hits for locus tags and gene names 
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step4_VCFtools_analysis"
OUTPUTDIR="${WORKDIR}/output/3b_filter_gff_hits_w_locus_tag"
mkdir -p "${OUTPUTDIR}"

#where unfiltered gff hits are located; these are the outputs from 3a_bedtools_intersect_candidate_windows.sh
INPUT_DIR="${WORKDIR}/output/3a_bedtools_intersect_candidate_windows"

#gff hits, locus tags and gene names will also be in their own subdirectory within the output directory
OUTPUTDIR="${WORKDIR}/output/3b_filter_gff_hits_w_locus_tag_and_gene_names"

#gene info
GENE_OUTPUTDIR="${OUTPUTDIR}/genes"
MASTER_GENE_LIST="${GENE_OUTPUTDIR}/master_gene_list.txt"
SORTED_MASTER_GENE_LIST="${GENE_OUTPUTDIR}/sorted_unique_master_gene_list.txt"

#locus tag info
LOCUS_OUTPUTDIR="${OUTPUTDIR}/locus_tags"
MASTER_LOCUS_LIST="${LOCUS_OUTPUTDIR}/master_locus_list.txt"
SORTED_MASTER_LOCUS_LIST="${LOCUS_OUTPUTDIR}/sorted_unique_master_locus_list.txt"

GENE_AND_LOCUS_LIST="${OUTPUTDIR}/master_gene_and_locus_list.txt"

mkdir -p "$OUTPUTDIR"
mkdir -p "$GENE_OUTPUTDIR"
mkdir -p "$LOCUS_OUTPUTDIR"

for f in "${INPUT_DIR}"/candidate_*_gff_hits.tsv; do
  [ -s "$f" ] || continue

  comp=$(basename "$f" _gff_hits.tsv)
  comp=${comp#candidate_}

  outfile="${OUTPUTDIR}/candidate_${comp}_gene_table.tsv"
  gene_out_file="${GENE_OUTPUTDIR}/candidate_${comp}.txt"
  locus_tag_out_file="${LOCUS_OUTPUTDIR}/candidate_${comp}.txt"
  gene_and_locus_out_file="${OUTPUTDIR}/candidate_${comp}_gene_and_locus_list.txt"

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
  tail -n +2 "$outfile" | cut -f7 | grep -v '^NA$' >> "$MASTER_GENE_LIST"

  tail -n +2 "$outfile" | cut -f8 | grep -v '^NA$' > "$locus_tag_out_file"
  tail -n +2 "$outfile" | cut -f8 | grep -v '^NA$' >> "$MASTER_LOCUS_LIST"

  tail -n +2 "$outfile" | cut -f7,8 | grep -v '^NA' | awk -F'\t' '{print $1"\t"$2}' > "$gene_and_locus_out_file"
  tail -n +2 "$outfile" | cut -f7,8 | grep -v '^NA' | awk -F'\t' '{print $1"\t"$2}' >> "$GENE_AND_LOCUS_LIST"

  echo "${comp}: filtering for NAs, wrote $(wc -l < "$locus_tag_out_file") locus tags to $(basename "$locus_tag_out_file")"
  echo "${comp}: filtering for NAs, wrote $(wc -l < "$gene_out_file") genes to $(basename "$gene_out_file")"

done

sort -u "$MASTER_LOCUS_LIST" -o "$SORTED_MASTER_LOCUS_LIST"
sort -u "$MASTER_GENE_LIST" -o "$SORTED_MASTER_GENE_LIST"
sort -u "$GENE_AND_LOCUS_LIST" -o "${OUTPUTDIR}/sorted_unique_master_gene_and_locus_list.txt"