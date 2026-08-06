#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=4
#SBATCH --job-name=file_creation
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/1_extract_per_gene/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step1.5_scoary2_output_processing/logfiles/1_extract_per_gene/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


# =============================================================================
# Script 1: 01_extract_per_gene.sh
#
# PURPOSE
#   Walk the scoary2 output directory tree, find every trait folder that
#   contains result.tsv + coverage-matrix.tsv, and write one output TSV
#   per gene that passes the significance filter.
#
#   Three context labels are extracted from the folder path and stored in
#   every output file so that information is never lost downstream:
#
#     run_folder    — top-level run directory name
#                     e.g. 4.85_individual_run_scoary2
#
#     analysis_type — second-level category folder describing WHAT was tested
#                     e.g. individual_antibiotic_resistance
#                          multidrug_resistance
#                          methylated_vs_unmethylated_trait
#                          methylated_vs_unmethylated_trait_no_farmB
#
#     trait         — the specific trait folder name
#                     e.g. AMP, TET, Multidrug, mdtM_methylated, baeS_methylated
#
# USAGE
#   bash 01_extract_per_gene.sh \
#       --scoary-root  /path/to/scoary2_output \
#       --outdir       /path/to/per_gene_files \
#       [--fq-cutoff   0.05] \
#       [--ep-cutoff   1.0]
#
#   --fq-cutoff  fisher_q threshold (default 0.05)
#   --ep-cutoff  empirical_p threshold (default 1.0 = disabled)
#                Leave at 1.0 for small n (19 isolates): empirical_p
#                permutation tests need larger n to be reliable.
#                Set to e.g. 0.05 to also apply empirical_p filter.
#
# OUTPUT
#   One TSV per passing (run × analysis_type × trait × gene):
#   <outdir>/<run>__<analysis_type>__<trait>__<gene>.tsv
#   <outdir>/00_extraction_log.txt
#
#   Each output TSV has three clearly labelled sections:
#   ## scoary2_stats        the full result.tsv row for this gene + header
#   ## per_isolate_coverage isolate | 0/1 presence for this gene only
#   ## file_metadata        key-value context: run, analysis_type, trait,
#                           gene, p-values, source file paths
#
# NOTE: scoary2 names its file result.tsv (no trailing 's').
#       This script accepts both result.tsv and results.tsv.
# =============================================================================

set -euo pipefail

# ============================================================================ #
# SECTION 1: Argument defaults
# ============================================================================ #
WORKDIR="/data/users/aikiror/AMR/Code"
SCOARY_ROOT="${WORKDIR}/step1/output"
OUTDIR="${WORKDIR}/step1.5_scoary2_output_processing/output/1_extract_per_gene"
FQ_CUTOFF=1.0   #1.0 not really filtering anything
EP_CUTOFF=1.0   # 1.0 = disabled

# ============================================================================ #
# SECTION 2: Argument parsing
#
# 'while [[ $# -gt 0 ]]' loops as long as there are arguments left.
# 'case "$1"' matches the current argument.
# 'shift 2' discards both the flag (e.g. --outdir) and its value (/some/path).
# ============================================================================ #
usage() {
    grep '^#' "$0" | grep -v '#!/' | sed 's/^# \{0,1\}//'
    exit 1
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --scoary-root)  SCOARY_ROOT="$2"; shift 2 ;;
        --outdir)       OUTDIR="$2";      shift 2 ;;
        --fq-cutoff)    FQ_CUTOFF="$2";   shift 2 ;;
        --ep-cutoff)    EP_CUTOFF="$2";   shift 2 ;;
        -h|--help)      usage ;;
        *) echo "Unknown argument: $1"; usage ;;
    esac
done

[[ -z "$SCOARY_ROOT" ]] && { echo "ERROR: --scoary-root is required"; exit 1; }
[[ -z "$OUTDIR"      ]] && { echo "ERROR: --outdir is required";      exit 1; }

# 'realpath' converts to absolute path, so the script works even when called
# from a different working directory
SCOARY_ROOT=$(realpath "$SCOARY_ROOT")
mkdir -p "$OUTDIR"

LOG="$OUTDIR/00_extraction_log.txt"
> "$LOG"    # create/truncate log file (> with no command = empty the file)

# ============================================================================ #
# SECTION 3: Log run configuration
#
# 'tee -a' writes to stdout (so you see it in the terminal) AND appends to
# the log file at the same time.
# ============================================================================ #
echo "=== 1_extract_per_gene.sh ==="              | tee -a "$LOG"
echo "Started     : $(date)"                        | tee -a "$LOG"
echo "SCOARY_ROOT : $SCOARY_ROOT"                   | tee -a "$LOG"
echo "OUTDIR      : $OUTDIR"                        | tee -a "$LOG"
echo "fq cutoff   : $FQ_CUTOFF  (1.0 = disabled)"   | tee -a "$LOG"
echo "ep cutoff   : $EP_CUTOFF  (1.0 = disabled)"   | tee -a "$LOG"
echo ""                                             | tee -a "$LOG"

# ============================================================================ #
# SECTION 4: Discover all result.tsv files recursively
#
# 'find -print0' uses null bytes (\0) as separators instead of newlines.
# This handles filenames with spaces or special characters safely.
# 'mapfile -d' reads the null-separated stream into a bash array.
# 'sort -z' sorts null-separated items so the output order is deterministic.
# ============================================================================ #
echo "Scanning for result.tsv files under: $SCOARY_ROOT" | tee -a "$LOG"

mapfile -d '' RESULT_FILES < <(
    find "$SCOARY_ROOT" \( -name "result.tsv" -o -name "results.tsv" \) \
        -print0 | sort -z
)

echo "Found ${#RESULT_FILES[@]} result file(s)" | tee -a "$LOG"
echo "" | tee -a "$LOG"

if [[ ${#RESULT_FILES[@]} -eq 0 ]]; then
    echo "ERROR: No result.tsv files found. Check --scoary-root path." | tee -a "$LOG"
    exit 1
fi

# ============================================================================ #
# SECTION 5: parse_path_labels — extract context labels from a file path
#
# Given the full path to a result.tsv, sets three global variables:
#   TRAIT         — the specific trait folder (e.g. AMP, mdtM_methylated)
#   ANALYSIS_TYPE — the analysis category folder (e.g. individual_antibiotic_resistance)
#   RUN_FOLDER    — the top-level run folder (e.g. 4.85_individual_run_scoary2)
#
# How it works:
#   'dirname'  returns the parent directory of a path
#   'basename' returns the last path component (filename or final dir name)
#
# We walk up the directory tree from result.tsv:
#   d1 = directory containing result.tsv  -> should be the trait dir
#   d2 = parent of d1                     -> should be "traits" (intermediate)
#   d3 = parent of d2                     -> should be analysis_type
#   d4 = parent of d3                     -> should be run_folder
#
# We check whether d2 is actually named "traits" to handle layout variants.
# ============================================================================ #
parse_path_labels() {
    local result_file="$1"
    local d1 d2 d3 d4

    d1=$(dirname  "$result_file")   # e.g. .../traits/AMP
    d2=$(dirname  "$d1")            # e.g. .../individual_antibiotic_resistance/traits
    d3=$(dirname  "$d2")            # e.g. .../individual_antibiotic_resistance
    d4=$(dirname  "$d3")            # e.g. .../4.85_individual_run_scoary2

    local b1 b2 b3 b4
    b1=$(basename "$d1")   # AMP
    b2=$(basename "$d2")   # traits
    b3=$(basename "$d3")   # individual_antibiotic_resistance
    b4=$(basename "$d4")   # 4.85_individual_run_scoary2

    if [[ "$b2" == "traits" ]]; then
        # Normal layout: run/analysis_type/traits/TRAIT/result.tsv
        TRAIT="$b1"
        ANALYSIS_TYPE="$b3"
        RUN_FOLDER="$b4"
    elif [[ "$b1" == "traits" ]]; then
        # Flat layout: run/analysis_type/traits/result.tsv (no per-trait dir)
        TRAIT="$b2"
        ANALYSIS_TYPE="$b2"
        RUN_FOLDER="$b3"
    else
        # No "traits/" intermediate: run/analysis_type/TRAIT/result.tsv
        TRAIT="$b1"
        ANALYSIS_TYPE="$b2"
        RUN_FOLDER="$b3"
    fi

    export TRAIT ANALYSIS_TYPE RUN_FOLDER
}

# ============================================================================ #
# SECTION 6: extract_coverage_column — pull one gene column from coverage matrix
#
# Arguments:
#   $1 — path to coverage-matrix.tsv
#   $2 — gene name (must match a column header exactly)
#
# Output (stdout): two-column TSV  isolate<TAB>0_or_1
#
# This is a plain bash function (not done inside awk) because it is called
# from the main bash loop, which avoids all the quoting complexity of
# calling shell commands from within an awk program.
#
# The awk inside this function:
#   NR==1 : find the column index (gcol) matching the gene name
#   NR>1  : print isolate ID (col 1) and the gene's presence value (col gcol)
# ============================================================================ #
extract_coverage_column() {
    local cov_file="$1"
    local gene="$2"

    awk -v gene="$gene" \
    'BEGIN { FS="\t"; OFS="\t"; gcol=0 }
     NR==1 {
         for (i=1; i<=NF; i++) if ($i == gene) gcol=i
         if (!gcol) {
             print "WARN: gene [" gene "] not found as column header in: " \
                 FILENAME > "/dev/stderr"
             exit 0
         }
         print "isolate", gene
     }
     NR>1 { if (gcol) print $1, $gcol }' \
    "$cov_file"
}

# ============================================================================ #
# SECTION 7: filter_significant_genes — parse result.tsv, return passing genes
#
# Reads result.tsv and prints one line per gene that passes the significance
# filter, in the format:
#   GENE<TAB>FQ_VAL<TAB>EP_VAL<TAB>FULL_ROW
#
# The FULL_ROW is the complete original result.tsv row (tab-separated),
# prefixed with the header line on the first output line so Section 1 of
# the output file is self-contained.
#
# Arguments:
#   $1 — path to result.tsv
#   $2 — fisher_q cutoff
#   $3 — empirical_p cutoff
#
# The awk program:
#   NR==1 : parse header into col[] lookup; validate required columns exist
#   NR>1  : apply filters; if passing, print gene name + values + full row
# ============================================================================ #
filter_significant_genes() {
    local result_file="$1"
    local fq_cut="$2"
    local ep_cut="$3"

    awk -v fq_cut="$fq_cut" -v ep_cut="$ep_cut" \
    'BEGIN { FS="\t"; OFS="\t" }

    NR==1 {
        # Build col["Gene"]=1, col["fisher_q"]=5, ... lookup table
        for (i=1; i<=NF; i++) col[$i]=i

        # Check required columns exist
        n = split("Gene fisher_q g+t+ g+t- g-t+ g-t-", req, " ")
        for (k=1; k<=n; k++) {
            if (!(req[k] in col)) {
                print "ERROR: missing column [" req[k] "] in: " FILENAME \
                    > "/dev/stderr"
                exit 1
            }
        }
        # Print a special header sentinel so the caller knows which fields
        # are in the full row
        print "##HEADER", $0
        next
    }

    NR>1 {
        gene   = $col["Gene"]
        fq_val = $col["fisher_q"]
        ep_val = (("empirical_p" in col) ? $col["empirical_p"] : "NA")

        # Filter 1: fisher_q must be within cutoff
        fq_pass = (fq_val + 0) <= (fq_cut + 0)

        # Filter 2: empirical_p — skip if cutoff=1 (disabled) or value is NA
        ep_disabled = (ep_cut + 0 >= 1.0)
        ep_missing  = (ep_val == "NA" || ep_val == "")
        ep_pass = (ep_disabled || ep_missing) ? 1 : (ep_val + 0) <= (ep_cut + 0)

        if (fq_pass && ep_pass) {
            # Output: gene TAB fq_val TAB ep_val TAB full_original_row
            print gene, fq_val, ep_val, $0
        }
    }' "$result_file"
}

# ============================================================================ #
# SECTION 8: make_safe_name — replace unsafe filename characters with "_"
#
# Arguments:  $1 — string to sanitise
# Output:     prints the safe version
# ============================================================================ #
make_safe_name() {
    echo "$1" | sed 's/[^A-Za-z0-9._-]/_/g'
}

# ============================================================================ #
# SECTION 9: Counters for the final summary
# '|| true' keeps set -e from aborting on arithmetic that returns 0
# ============================================================================ #
TRAIT_COUNT=0
GENE_COUNT=0
SKIP_COUNT=0

# ============================================================================ #
# SECTION 10: Main loop
#
# For each result.tsv discovered by find:
#   a) Parse path to get TRAIT, ANALYSIS_TYPE, RUN_FOLDER
#   b) Locate the paired coverage-matrix.tsv
#   c) Run filter_significant_genes; iterate over passing genes
#   d) For each passing gene, assemble the three-section output file
# ============================================================================ #
for RESULT_FILE in "${RESULT_FILES[@]}"; do

    TRAIT_DIR=$(dirname "$RESULT_FILE")

    # 10a: Derive context labels from the path
    parse_path_labels "$RESULT_FILE"
    # TRAIT, ANALYSIS_TYPE, RUN_FOLDER are now set

    echo "---"                                        | tee -a "$LOG"
    echo "run_folder    : $RUN_FOLDER"                | tee -a "$LOG"
    echo "analysis_type : $ANALYSIS_TYPE"             | tee -a "$LOG"
    echo "trait         : $TRAIT"                     | tee -a "$LOG"
    echo "result file   : $RESULT_FILE"               | tee -a "$LOG"

    # 10b: Find the paired coverage-matrix.tsv
    COVERAGE="$TRAIT_DIR/coverage-matrix.tsv"
    if [[ ! -f "$COVERAGE" ]]; then
        echo "WARN: No coverage-matrix.tsv alongside $RESULT_FILE — skipping" \
            | tee -a "$LOG"
        ((SKIP_COUNT++)) || true
        continue
    fi

    ((TRAIT_COUNT++)) || true

    # 10c: Get all genes that pass the significance filter.
    # filter_significant_genes outputs:
    #   line 1:  ##HEADER <tab-separated result.tsv header>
    #   lines 2+: gene<TAB>fq_val<TAB>ep_val<TAB>full_result_row
    #
    # We read the output into a bash array (one element per line).
    # 'mapfile' reads lines; IFS= and -r preserve whitespace and backslashes.
    RESULTS_HEADER=""
    n_genes_this_trait=0

    while IFS= read -r line; do

        # The first output line is the header sentinel
        if [[ "$line" == "##HEADER"* ]]; then
            # Strip the sentinel prefix to get the bare header
            RESULTS_HEADER="${line#"##HEADER	"}"
            continue
        fi

        [[ -z "$line" ]] && continue

        # Parse the output fields: gene, fq_val, ep_val, full_row
        # 'cut -f' extracts tab-delimited fields
        GENE=$(echo "$line" | cut -f1)
        FQ_VAL=$(echo "$line" | cut -f2)
        EP_VAL=$(echo "$line" | cut -f3)
        FULL_ROW=$(echo "$line" | cut -f4-)

        # 10d: Build the output file for this gene
        SAFE_RUN=$(make_safe_name "$RUN_FOLDER")
        SAFE_AT=$(make_safe_name  "$ANALYSIS_TYPE")
        SAFE_TR=$(make_safe_name  "$TRAIT")
        SAFE_GENE=$(make_safe_name "$GENE")

        OUTFILE="$OUTDIR/${SAFE_RUN}__${SAFE_AT}__${SAFE_TR}__${SAFE_GENE}.tsv"

        # ------------------------------------------------------------------ #
        # OUTPUT SECTION 1: scoary2_stats
        #
        # Contains the full result.tsv header row followed by this gene's row.
        # Writing the header here makes the section self-contained: anyone
        # can open just this file and understand what each column means
        # without needing the original result.tsv.
        # ------------------------------------------------------------------ #
        {
            echo "## scoary2_stats"
            echo "$RESULTS_HEADER"
            echo "$FULL_ROW"
            echo ""
        } > "$OUTFILE"

        # ------------------------------------------------------------------ #
        # OUTPUT SECTION 2: per_isolate_coverage
        #
        # Two columns: isolate ID and 0/1 presence for this specific gene.
        # We call extract_coverage_column (defined in Section 6), which reads
        # coverage-matrix.tsv and extracts just the column for this gene.
        #
        # The coverage matrix has ALL genes as columns; we only want one.
        # This keeps output files small and focused on one gene at a time.
        # ------------------------------------------------------------------ #
        {
            echo "## per_isolate_coverage"
            extract_coverage_column "$COVERAGE" "$GENE"
            echo ""
        } >> "$OUTFILE"

        # ------------------------------------------------------------------ #
        # OUTPUT SECTION 3: file_metadata
        #
        # Key-value pairs capturing every piece of context for this file.
        # This section is what allows script 02 to reconstruct the full
        # analytical context (what run, what type of analysis, what trait)
        # when collating files from multiple scoary2 runs.
        #
        # 'run_folder' and 'analysis_type' are the critical additions
        # compared to the original script — they encode WHAT WAS TESTED.
        # ------------------------------------------------------------------ #
        {
            echo "## file_metadata"
            printf "run_folder\t%s\n"      "$RUN_FOLDER"
            printf "analysis_type\t%s\n"   "$ANALYSIS_TYPE"
            printf "trait\t%s\n"           "$TRAIT"
            printf "gene\t%s\n"            "$GENE"
            printf "fisher_q\t%s\n"        "$FQ_VAL"
            printf "empirical_p\t%s\n"     "$EP_VAL"
            printf "source_result\t%s\n"   "$RESULT_FILE"
            printf "source_coverage\t%s\n" "$COVERAGE"
        } >> "$OUTFILE"

        echo "  -> wrote: $OUTFILE" | tee -a "$LOG"
        ((n_genes_this_trait++)) || true
        ((GENE_COUNT++)) || true

    done < <(filter_significant_genes "$RESULT_FILE" "$FQ_CUTOFF" "$EP_CUTOFF")

    echo "  genes written: $n_genes_this_trait" | tee -a "$LOG"

done

# ============================================================================ #
# SECTION 11: Final summary
# ============================================================================ #
echo ""                                        | tee -a "$LOG"
echo "====================================="   | tee -a "$LOG"
echo "Trait folders processed : $TRAIT_COUNT"  | tee -a "$LOG"
echo "Trait folders skipped   : $SKIP_COUNT"   | tee -a "$LOG"
echo "Gene files written      : $GENE_COUNT"   | tee -a "$LOG"
echo "Output directory        : $OUTDIR"       | tee -a "$LOG"
echo "Finished: $(date)"                       | tee -a "$LOG"