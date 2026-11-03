#!/bin/bash
#SBATCH --time=0:15:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=extract_candidate_gene_MKado
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/5a_extract_candidate_gene_MKado/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step4_MKtest/logFiles/5a_extract_candidate_gene_MKado/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#/data/users/aikiror/AMR/Code/step4_MKtest/5a_extract_candidate_gene_MKado.sh

# Extract one candidate gene from every isolate's snps.consensus.subs.fa
# plus the outgroup's snps.consensus.subs.fa, using 1527.gff coordinates.
# Produces one combined multi-FASTA per gene with ISO_/EALB_ headers,
# ready for MKado's -i/-o pattern matching (pending alignment if indels found).

set -euo pipefail

#load moudules 
module load BEDTools/2.30.0-GCC-10.3.0 #bedtools
module load BCFtools/1.12-GCC-10.3.0 #tabix

GENE_ID="BDFCGIOG_02137_pheT"        # locus tag, matching 1527.gff
CONTIG="ctg.s1/p/c/000000/0"         # from 1527.gff
START="2238148"          # 1-based, from 1527.gff
END="2240535"            # 1-based, from 1527.gff
STRAND="+"                 # from 1527.gff

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step4_MKtest"

ISOLATE_SNIPPY_ROOT="${WORKDIR}/output/2a_snippy_multi_run_on_isolates_w_fasta"  # one subdir per isolate
OUTGROUP_SNIPPY_DIR="${WORKDIR}/output/2b_snippy_run_on_outgroups/e_albertii_outgroup1"   # E. albertii snippy output dir (vs. 1527)
OUTDIR="${WORKDIR}/output/5a_extract_candidate_gene_MKado/${GENE_ID}"

mkdir -p "$OUTDIR"
COMBINED="${OUTDIR}/${GENE_ID}_combined.fasta"
> "$COMBINED"

BED_START=$((START - 1))  # BED is 0-based half-open

extract_region () {
    local consensus_fa="$1"
    local label="$2"

    if [[ ! -f "$consensus_fa" ]]; then
        echo "WARNING: missing $consensus_fa — skipping $label" >&2
        return
    fi

    echo -e "${CONTIG}\t${BED_START}\t${END}\t${GENE_ID}\t0\t${STRAND}" > /tmp/${GENE_ID}_${label}.bed
    seq=$(bedtools getfasta -fi "$consensus_fa" -bed /tmp/${GENE_ID}_${label}.bed -s -fo - | tail -n +2)
    echo ">${label}" >> "$COMBINED"
    echo "$seq" >> "$COMBINED"
    rm -f /tmp/${GENE_ID}_${label}.bed
}

# bcftools view -r requires a bgzipped + tabix-indexed VCF (it does random-
# access jumping via the .tbi index). Rather than modify the original
# snps.vcf in place, this makes an indexed .gz copy alongside it once, and
# reuses it on subsequent runs instead of re-indexing every time.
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

# ---- 1. Extract from all 19 isolates ---------------------------------------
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

# ---- 2. Extract from outgroup, with the same indel check (expect more risk here) --
extract_region "${OUTGROUP_SNIPPY_DIR}/snps.consensus.subs.fa" "EALB_ealbertii"

if [[ -f "${OUTGROUP_SNIPPY_DIR}/snps.vcf" ]]; then
    # same indexing requirement and quoting rationale as the isolate loop above
    og_indexed_vcf=$(ensure_indexed_vcf "${OUTGROUP_SNIPPY_DIR}/snps.vcf")
    og_indel_count=$(bcftools view -H -v indels -r "${CONTIG}:${START}-${END}" "$og_indexed_vcf" 2>/dev/null | wc -l)
    if [[ "$og_indel_count" -gt 0 ]]; then
        echo "WARNING: outgroup has ${og_indel_count} indel(s) in ${GENE_ID} region." >&2
        echo "         subs.fa-based extraction is likely WRONG here — this gene needs the full" >&2
        echo "         BLAST + protein-align + PAL2NAL route instead of direct coordinate extraction." >&2
    fi
fi

echo "Combined FASTA: ${COMBINED}"
echo "$(grep -c '^>' "$COMBINED") sequences written."