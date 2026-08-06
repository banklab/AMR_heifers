#!/bin/bash
#SBATCH --mem=8gb
#SBATCH --cpus-per-task=16
#SBATCH --time=0:30:00
#SBATCH --job-name=bedtools_intersect
#SBATCH --output=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/4b_convert_candidate_regions_to_bed/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst/logFiles/4b_convert_candidate_regions_to_bed/error_%J.e
#SBATCH --partition=pibu_el8

WORKDIR="/data/users/aikiror/AMR/Code/alt_step2_vcftools_fst"
OUTPUT_DIR="${WORKDIR}/output/4b_convert_candidate_regions_to_bed"
CLEAN_GFF_FILE="${WORKDIR}/output/4a_generate_clean_gff_1527/1527_clean.gff"
WINDOWS_BED="/data/users/aikiror/AMR/candidate_windows.bed"

OUTPUT_FILE="${OUTPUT_DIR}/candidate_genes.txt"

#make output directory if it doesn't exist
mkdir -p $OUTPUT_DIR

#load bedtools module
module load BEDTools/2.30.0-GCC-10.3.0

bedtools intersect \
    -a $WINDOWS_BED \
    -b $CLEAN_GFF_FILE \
    -wa -wb > $OUTPUT_FILE

cat $OUTPUT_FILE | awk '{print $NF}' | sort -u > ${OUTPUT_DIR}/candidate_genes_unique.txt

# safer approach - use split on = instead of hardcoded offsets
cat $OUTPUT_FILE | awk 'BEGIN{OFS="\t"; print "win_chr","win_start","win_end","feat_chr","source","feature","feat_start","feat_end","score","strand","frame","ID","name","db_xref","gene","inference","uniprot","locus_tag","product"} {
    win_chr=$1; win_start=$2; win_end=$3
    feat_chr=$4; source=$5; feature=$6
    feat_start=$7; feat_end=$8
    score=$9; strand=$10; frame=$11
    attrs=$12

    ID="-"; name="-"; db_xref="-"; gene="-"
    inference="-"; uniprot="-"; locus_tag="-"; product="-"

    n=split(attrs, a, ";")
    for(i=1; i<=n; i++) {
        # split each attribute on first = only
        eq=index(a[i], "=")
        key=substr(a[i], 1, eq-1)
        val=substr(a[i], eq+1)

        if(key=="ID")        ID=val
        if(key=="Name")      name=val
        if(key=="db_xref")   db_xref=val
        if(key=="gene")      gene=val
        if(key=="inference") {
            inference=val
            if(val ~ /UniProtKB:/) {
                split(val, u, "UniProtKB:")
                split(u[2], v, ",")
                uniprot=v[1]
            }
        }
        if(key=="locus_tag") locus_tag=val
        if(key=="product")   product=val
    }

    print win_chr, win_start, win_end, feat_chr, source, feature, feat_start, feat_end, score, strand, frame, ID, name, db_xref, gene, inference, uniprot, locus_tag, product
}' > ${OUTPUT_DIR}/candidate_genes_parsed.tsv

# cat $OUTPUT_FILE | awk 'BEGIN{OFS="\t"; print "win_chr","win_start","win_end","feat_chr","source","feature","feat_start","feat_end","strand","frame","ID","inference","locus_tag","note","product"} {
#     # first 9 cols from bedtools -wa output (window)
#     win_chr=$1; win_start=$2; win_end=$3
#     # next 9 cols from -wb output (gff)
#     feat_chr=$4; source=$5; feature=$6; feat_start=$7; feat_end=$8; strand=$10; frame=$11
    
#     # parse the attributes column (col 12 in bedtools -wa -wb output)
#     attrs=$12
    
#     # extract each attribute
#     ID=""; inference=""; locus_tag=""; note=""; product=""
    
#     n=split(attrs, a, ";")
#     for(i=1; i<=n; i++) {
#         if(a[i] ~ /^ID=/)         ID=substr(a[i], 4)
#         if(a[i] ~ /^inference=/)   inference=substr(a[i], 11)
#         if(a[i] ~ /^locus_tag=/)   locus_tag=substr(a[i], 11)
#         if(a[i] ~ /^note=/)        note=substr(a[i], 6)
#         if(a[i] ~ /^product=/)     product=substr(a[i], 9)
#     }
    
#     # replace empty fields with -
#     if(ID=="")        ID="-"
#     if(inference=="") inference="-"
#     if(locus_tag=="") locus_tag="-"
#     if(note=="")      note="-"
#     if(product=="")   product="-"
    
#     print win_chr, win_start, win_end, feat_chr, source, feature, feat_start, feat_end, strand, frame, ID, inference, locus_tag, note, product
# }' > ${OUTPUT_DIR}/candidate_genes_parsed.tsv