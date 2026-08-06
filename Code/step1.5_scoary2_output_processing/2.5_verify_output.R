#=============================================================================
# Script 2b: 02b_verify_output.R
#
# PURPOSE
#   Runs a series of checks on the master_long.tsv produced by script 02
#   to verify that the join between coverage data and metadata worked correctly,
#   and that discordance classification is internally consistent.
#
# USAGE
#   Rscript 02b_verify_output.R \
#       --master    /path/to/collated_output/master_long.tsv \
#       --metadata  /path/to/isolate_metadata.tsv \
#       --per-gene-dir /path/to/per_gene_files
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
})

args <- commandArgs(trailingOnly = TRUE)
parse_arg <- function(flag, default = NULL) {
  idx <- which(args == flag)
  if (length(idx) > 0 && idx < length(args)) return(args[idx + 1])
  default
}

MASTER_FILE   <- parse_arg("--master",       "collated_output/master_long.tsv")
METADATA_FILE <- parse_arg("--metadata",     "isolate_metadata.tsv")
PER_GENE_DIR  <- parse_arg("--per-gene-dir", "per_gene_files")

cat("=== 02b_verify_output.R ===\n")
cat("master    :", MASTER_FILE,   "\n")
cat("metadata  :", METADATA_FILE, "\n\n")

master   <- read_tsv(MASTER_FILE,   show_col_types = FALSE)
metadata <- read_tsv(METADATA_FILE, show_col_types = FALSE) |>
              mutate(isolate = as.character(isolate))

pass <- 0
fail <- 0

check <- function(label, condition, detail = NULL) {
  if (condition) {
    cat("  PASS:", label, "\n")
    pass <<- pass + 1
  } else {
    cat("  FAIL:", label, "\n")
    if (!is.null(detail)) cat("        ", detail, "\n")
    fail <<- fail + 1
  }
}

# ============================================================================ #
# CHECK 1: No NAs in key columns after join
# If the join on isolate ID failed for any rows, metadata columns will be NA.
# ============================================================================ #
cat("\n--- 1. Join completeness ---\n")

na_phenotype <- sum(is.na(master$phenotype))
na_farm      <- sum(is.na(master$farm))
na_season    <- sum(is.na(master$season))

check("No NA in phenotype after join",
      na_phenotype == 0,
      paste(na_phenotype, "rows have NA phenotype — isolate IDs may not match"))
check("No NA in farm after join",
      na_farm == 0,
      paste(na_farm, "rows have NA farm"))
check("No NA in season after join",
      na_season == 0,
      paste(na_season, "rows have NA season"))

# Show which isolates failed to join if any
if (na_phenotype > 0) {
  bad <- master |> filter(is.na(phenotype)) |> distinct(isolate)
  cat("    Isolates with no metadata match:", paste(bad$isolate, collapse = ", "), "\n")

  meta_ids   <- sort(unique(metadata$isolate))
  master_ids <- sort(unique(master$isolate))
  only_master <- setdiff(master_ids, meta_ids)
  only_meta   <- setdiff(meta_ids, master_ids)
  if (length(only_master) > 0)
    cat("    In master but not metadata:", paste(only_master, collapse = ", "), "\n")
  if (length(only_meta) > 0)
    cat("    In metadata but not master:", paste(only_meta, collapse = ", "), "\n")
}

# ============================================================================ #
# CHECK 2: Isolate IDs are consistent across sources
# ============================================================================ #
cat("\n--- 2. Isolate ID consistency ---\n")

master_isolates   <- sort(unique(master$isolate))
metadata_isolates <- sort(unique(metadata$isolate))

check("All master isolates exist in metadata",
      length(setdiff(master_isolates, metadata_isolates)) == 0,
      paste("Missing from metadata:",
            paste(setdiff(master_isolates, metadata_isolates), collapse = ", ")))

check("All metadata isolates appear in master",
      length(setdiff(metadata_isolates, master_isolates)) == 0,
      paste("Missing from master:",
            paste(setdiff(metadata_isolates, master_isolates), collapse = ", ")))

# ============================================================================ #
# CHECK 3: ARG_present matches gene_presence in coverage files
# Spot-check: for each per-gene file, verify that the ARG_present values
# in master_long match the raw 0/1 values in the coverage-matrix.tsv
# ============================================================================ #
cat("\n--- 3. ARG_present vs raw coverage matrix (spot check) ---\n")

gene_files <- list.files(PER_GENE_DIR, pattern = "\\.tsv$", full.names = TRUE)
# Sample up to 5 files to check
set.seed(42)
sample_files <- sample(gene_files, min(5, length(gene_files)))

for (f in sample_files) {
  lines     <- readLines(f)
  cov_start <- which(str_starts(lines, "## per_isolate_coverage")) + 1
  cov_end   <- which(str_starts(lines, "## file_metadata")) - 1

  if (length(cov_start) == 0 || length(cov_end) == 0) next

  cov_lines <- lines[cov_start:cov_end]
  cov_lines <- cov_lines[nchar(trimws(cov_lines)) > 0]
  cov_raw   <- read_tsv(I(paste(cov_lines, collapse = "\n")), show_col_types = FALSE,
                         col_types = cols(isolate = col_character(), .default = col_integer()))

  # Get metadata block to find trait/gene
  meta_start <- which(str_starts(lines, "## file_metadata")) + 1
  meta_lines <- lines[meta_start:length(lines)]
  meta_lines <- meta_lines[nchar(trimws(meta_lines)) > 0]
  kv         <- str_split_fixed(meta_lines, "\t", 2)
  kv_list    <- setNames(as.list(str_trim(kv[,2])), str_trim(kv[,1]))

  this_trait <- kv_list[["trait"]]
  this_gene  <- kv_list[["gene"]]
  this_eval  <- kv_list[["analysis_type"]]

  # Pull matching rows from master
  master_sub <- master |>
    filter(evaluation == this_eval,
           trait      == this_trait,
           gene       == this_gene) |>
    select(isolate, ARG_present)

  if (nrow(master_sub) == 0) {
    cat("  SKIP: no matching rows in master for",
        this_eval, "/", this_trait, "/", this_gene, "\n")
    next
  }

  # Join and compare
  gene_col <- names(cov_raw)[2]
  cov_check <- cov_raw |>
    mutate(isolate   = as.character(isolate),
           cov_value = as.integer(.data[[gene_col]])) |>
    left_join(master_sub |> mutate(isolate = as.character(isolate)),
              by = "isolate")

  mismatches <- cov_check |>
    filter(cov_value != ARG_present)

  check(
    paste0("Coverage matches master: ", this_trait, " / ", this_gene),
    nrow(mismatches) == 0,
    paste(nrow(mismatches), "mismatches between coverage-matrix and ARG_present")
  )

  if (nrow(mismatches) > 0) {
    print(mismatches)
  }
}

# ============================================================================ #
# CHECK 4: Discordance classification is internally consistent
# g+t+ : ARG_present=1, phenotype_resistant=TRUE
# g+t- : ARG_present=1, phenotype_resistant=FALSE
# g-t+ : ARG_present=0, phenotype_resistant=TRUE
# g-t- : ARG_present=0, phenotype_resistant=FALSE
# ============================================================================ #
cat("\n--- 4. Discordance classification consistency ---\n")

class_check <- master |>
  filter(!is.na(discordance_class)) |>
  mutate(
    expected_class = case_when(
      ARG_present == 1 &  phenotype_resistant ~ "g+t+",
      ARG_present == 1 & !phenotype_resistant ~ "g+t-",
      ARG_present == 0 &  phenotype_resistant ~ "g-t+",
      ARG_present == 0 & !phenotype_resistant ~ "g-t-"
    )
  )

wrong_class <- class_check |> filter(discordance_class != expected_class)

check("All discordance_class values match ARG_present + phenotype_resistant",
      nrow(wrong_class) == 0,
      paste(nrow(wrong_class), "rows have inconsistent classification"))

if (nrow(wrong_class) > 0) {
  cat("    Inconsistent rows:\n")
  print(wrong_class |>
    select(isolate, trait, gene, ARG_present, phenotype_resistant,
           discordance_class, expected_class, phenotype))
}

# ============================================================================ #
# CHECK 5: Phenotype-trait matching makes biological sense
# For each trait (e.g. AMP), check that isolates classified as
# phenotype_resistant=TRUE actually have that drug in their phenotype string.
# ============================================================================ #
cat("\n--- 5. Phenotype-trait token matching ---\n")

# For each trait, show a cross-tab of phenotype_resistant vs. phenotype strings
# so you can visually confirm the matching is correct
trait_summary <- master |>
  distinct(isolate, trait, phenotype_resistant, phenotype) |>
  count(trait, phenotype_resistant, phenotype) |>
  arrange(trait, phenotype_resistant, desc(n))

cat("  Cross-tab of trait x phenotype_resistant x phenotype:\n")
print(trait_summary, n = 50)

# Flag any case where phenotype_resistant=TRUE but the trait drug name
# doesn't appear in the phenotype string (possible token mismatch)
suspicious <- master |>
  filter(phenotype_resistant == TRUE) |>
  distinct(isolate, trait, phenotype) |>
  mutate(
    trait_upper     = str_to_upper(trait),
    phenotype_upper = str_to_upper(phenotype),
    token_found     = str_detect(phenotype_upper, trait_upper)
  ) |>
  filter(!token_found)

check("phenotype_resistant=TRUE rows contain trait token in phenotype string",
      nrow(suspicious) == 0,
      paste(nrow(suspicious),
            "rows marked resistant but trait token not found in phenotype"))

if (nrow(suspicious) > 0) {
  cat("    These rows may indicate a trait-phenotype naming mismatch:\n")
  print(suspicious |> select(isolate, trait, phenotype))
  cat("    -> Check phenotype_matches_trait() in script 02 if these look wrong\n")
}

# ============================================================================ #
# CHECK 6: Contingency table counts are consistent with per-trait totals
# g+t+ + g+t- + g-t+ + g-t- should equal n isolates for every gene
# ============================================================================ #
cat("\n--- 6. Contingency table row sums ---\n")

# n_isolates must be counted per evaluation group, not globally —
# some runs deliberately exclude farms (e.g. no_farmB runs have n=17, not 19)
isolates_per_eval <- master |>
  group_by(evaluation) |>
  summarise(n_isolates_in_run = n_distinct(isolate), .groups = "drop")

contig_check <- master |>
  distinct(evaluation, trait, gene,
           g_plus_t_plus, g_plus_t_minus, g_minus_t_plus, g_minus_t_minus) |>
  mutate(row_total = g_plus_t_plus + g_plus_t_minus +
                     g_minus_t_plus + g_minus_t_minus) |>
  left_join(isolates_per_eval, by = "evaluation") |>
  filter(row_total != n_isolates_in_run)

check("Contingency table rows sum to n isolates (per evaluation group)",
      nrow(contig_check) == 0,
      paste(nrow(contig_check),
            "gene(s) where contingency counts don't match isolate n for that run"))

if (nrow(contig_check) > 0) {
  cat("    NOTE: if evaluation name contains 'no_farm' this is expected —
")
  cat("    those runs excluded a farm so n < total isolates.
")
  print(contig_check |>
    select(evaluation, trait, gene, row_total, n_isolates_in_run))
}

# ============================================================================ #
# SUMMARY
# ============================================================================ #
cat("\n===========================\n")
cat("Checks passed:", pass, "\n")
cat("Checks failed:", fail, "\n")

if (fail == 0) {
  cat("All checks passed — join and classification look correct.\n")
} else {
  cat("Review the FAIL items above before proceeding to visualisation.\n")
}