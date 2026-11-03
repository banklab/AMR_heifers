#!/bin/bash
#SBATCH --time=0:10:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=extract_candidate_gene_MKado_array
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/5e_extract_candidate_gene_MKado_from_20kb_windows/output_%A_%a.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/5e_extract_candidate_gene_MKado_from_20kb_windows/error_%A_%a.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail
#SBATCH --array=1-206%25

#change SBATCH --array based off of the number of candidate locus tags in the master list (sorted_unique_master_locus_list.txt) [CANDIDATE_GENES_LOCUS_TAGS] in Code/redo_altStep2_w_smaller_window_size/output/4c_filter_gff_hits_for_locus_tags/locus_tags
#/data/users/aikiror/AMR/Code/step4_MKtest/5e_extract_candidate_gene_MKado_from_20kb_windows

# Per-array-task version of the candidate gene extraction: GENE_ID, CONTIG,
# START, END, STRAND are looked up per task from master_gene_list.txt
# (indexed by SLURM_ARRAY_TASK_ID) and 1527_clean.gff, instead of being
# hardcoded per single-gene run. Everything downstream (isolate loop, indel
# check, combined FASTA) is unchanged from the manually-run single-gene
# version (the corrected BDFCGIOG_02137_pheT run, START=2238148 END=2240535,
# not the earlier window-coordinate version).

set -euo pipefail

#load modules
module load BEDTools/2.30.0-GCC-10.3.0 #bedtools
module load BCFtools/1.12-GCC-10.3.0 #tabix

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"

CANDIDATE_GENES_LOCUS_TAGS="${PROJDIR}/Code/redo_altStep2_w_smaller_window_size/output/3b_filter_gff_hits_w_locus_tag_and_gene_names/locus_tags/sorted_unique_master_locus_list.txt"

GFF_1527="${PROJDIR}/Code/alt_step2_vcftools_fst/output/4a_generate_clean_gff_1527/1527_clean.gff"

ISOLATE_SNIPPY_ROOT="${WORKDIR}/output/2a_snippy_multi_run_on_isolates_w_fasta"
OUTGROUP_SNIPPY_DIR="${WORKDIR}/output/2b_snippy_run_on_outgroups/e_albertii_outgroup1"

# ---- 0. Resolve this array task's locus tag ---------------------------------
LOCUS_TAG=$(sed -n "${SLURM_ARRAY_TASK_ID}p" "$CANDIDATE_GENES_LOCUS_TAGS")
if [[ -z "$LOCUS_TAG" ]]; then
    echo "ERROR: no locus tag found at line ${SLURM_ARRAY_TASK_ID} of ${CANDIDATE_GENES_LOCUS_TAGS}" >&2
    exit 1
fi

# ---- 1. Look up this gene's coordinates from the GFF -------------------------
# Same attribute-parsing convention already used elsewhere in this project
# (4c_filter_gff_hits_for_locus_tags): split attrs on ';', find each key by
# index() of '=', rather than a fragile regex. Also pulls gene= symbol if
# present, purely for a readable output dir name (falls back to "NA" for
# genes with no assigned symbol) — matches the manual "_pheT"-style naming
# used in the single-gene run this array replaces.
GFF_HIT=$(awk -F'\t' -v tag="$LOCUS_TAG" '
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
            print $1 "\t" $4 "\t" $5 "\t" $7 "\t" sym
            exit
        }
    }
' "$GFF_1527")

if [[ -z "$GFF_HIT" ]]; then
    echo "ERROR: locus tag ${LOCUS_TAG} not found as a CDS in ${GFF_1527}" >&2
    exit 1
fi

IFS=$'\t' read -r CONTIG START END STRAND GENE_SYMBOL <<< "$GFF_HIT"

if [[ "$GENE_SYMBOL" != "NA" ]]; then
    GENE_ID="${LOCUS_TAG}_${GENE_SYMBOL}"
else
    GENE_ID="$LOCUS_TAG"
fi

echo "Task ${SLURM_ARRAY_TASK_ID}: ${LOCUS_TAG} -> GENE_ID=${GENE_ID}, ${CONTIG}:${START}-${END} (${STRAND})"

OUTDIR="${WORKDIR}/output/5e_extract_candidate_gene_MKado_from_20kb_windows/${GENE_ID}"
mkdir -p "$OUTDIR"
COMBINED="${OUTDIR}/${GENE_ID}_combined.fasta" > "$COMBINED"

#start position is being gotten from gff file, but bedtools uses a diff coordinate system - so changing that
BED_START=$((START - 1))  # BED is 0-based half-open

extract_region () {
    local consensus_fa="$1"
    local label="$2"

    if [[ ! -f "$consensus_fa" ]]; then
        echo "WARNING: missing $consensus_fa — skipping $label" >&2
        return
    fi

    echo -e "${CONTIG}\t${BED_START}\t${END}\t${GENE_ID}\t0\t${STRAND}" > /tmp/${GENE_ID}_${label}_${SLURM_ARRAY_TASK_ID}.bed
    seq=$(bedtools getfasta -fi "$consensus_fa" -bed /tmp/${GENE_ID}_${label}_${SLURM_ARRAY_TASK_ID}.bed -s -fo - | tail -n +2)
    echo ">${label}" >> "$COMBINED"
    echo "$seq" >> "$COMBINED"
    rm -f /tmp/${GENE_ID}_${label}_${SLURM_ARRAY_TASK_ID}.bed
}

# bcftools view -r requires a bgzipped + tabix-indexed VCF. Indexed copies
# are shared/reused across array tasks (only built if missing) — but note
# the first few array tasks to touch a given isolate's VCF concurrently
# could race to create the same .gz/.tbi simultaneously if the throttle is
# high. Safe to ignore for a modest throttle (see the sbatch %N note at the
# top); if you see indexing race errors, pre-index all isolates once in a
# single serial pass before launching the array.
ensure_indexed_vcf () {
    local raw_vcf="$1"
    local indexed="${raw_vcf}.gz"

    if [[ ! -f "$indexed" ]]; then
        bgzip -c "$raw_vcf" > "$indexed"
        tabix -p vcf "$indexed"
    elif [[ ! -f "${indexed}.tbi" ]]; then
        tabix -p vcf "$indexed"
    fi

    echo "$indexed"
}

# ---- 2. Extract from all 19 isolates ---------------------------------------
for isolate_dir in "${ISOLATE_SNIPPY_ROOT}"/*/; do
    isolate_id=$(basename "$isolate_dir")
    extract_region "${isolate_dir}/snps.consensus.subs.fa" "ISO_${isolate_id}"

    # flag indels in this isolate's region — subs.fa silently drops them,
    # so worth knowing if any exist even though isolates are expected SNP-only
    if [[ -f "${isolate_dir}/snps.vcf" ]]; then
        # -v indels: bcftools' own variant-type classification. -r requires
        # an indexed VCF (see ensure_indexed_vcf above) — plain snps.vcf
        # alone won't work with -r. Region string quoted — contig names in
        # this project contain slashes (e.g. 'ctg.s1/p/c/000000/0'), which
        # must stay inside quotes for bcftools -r to parse correctly.
        indexed_vcf=$(ensure_indexed_vcf "${isolate_dir}/snps.vcf")
        indel_count=$(bcftools view -H -v indels -r "${CONTIG}:${START}-${END}" "$indexed_vcf" 2>/dev/null | wc -l)
        if [[ "$indel_count" -gt 0 ]]; then
            echo "WARNING: ${isolate_id} has ${indel_count} indel(s) in ${GENE_ID} region — subs.fa extraction omits these, verify before trusting" >&2
        fi
    fi
done

# ---- 3. Extract from outgroup, with the same indel check (expect more risk here) --
extract_region "${OUTGROUP_SNIPPY_DIR}/snps.consensus.subs.fa" "EALB_ealbertii"

if [[ -f "${OUTGROUP_SNIPPY_DIR}/snps.vcf" ]]; then
    # same indexing requirement and quoting rationale as the isolate loop above
    og_indexed_vcf=$(ensure_indexed_vcf "${OUTGROUP_SNIPPY_DIR}/snps.vcf")
    og_indel_count=$(bcftools view -H -v indels -r "${CONTIG}:${START}-${END}" "$og_indexed_vcf" 2>/dev/null | wc -l)
    if [[ "$og_indel_count" -gt 0 ]]; then
        echo "WARNING: outgroup has ${og_indel_count} indel(s) in ${GENE_ID} region." >&2
        echo "         subs.fa-based extraction is likely WRONG here — this isolate/outgroup needs" >&2
        echo "         re-extraction from its true assembly, not just realignment of this file." >&2
    fi
fi

echo "Combined FASTA: ${COMBINED}"
echo "$(grep -c '^>' "$COMBINED") sequences written."