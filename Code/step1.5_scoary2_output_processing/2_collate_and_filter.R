#!/usr/bin/env Rscript
# =============================================================================
# Script 2: 02_collate_and_filter.R
#
# PURPOSE
#   Reads all per-(trait, gene) TSV files produced by 01_extract_per_gene.sh,
#   joins them with isolate metadata (phenotype, ST, plasmid, farm, season),
#   classifies each isolate × gene combination by discordance category, and
#   writes:
#     master_long.tsv        — all isolates × all significant genes, annotated
#     discordant_all.tsv     — g+t- and g-t+ rows only
#     discordant_gplus_tminus.tsv — gene present, phenotype absent (silent ARG)
#     discordant_gminus_tplus.tsv — phenotype present, gene absent (mystery R)
#
# USAGE
#   Rscript 02_collate_and_filter.R \
#       --per-gene-dir  /path/to/per_gene_files \
#       --metadata      /path/to/isolate_metadata.tsv \
#       --outdir        /path/to/collated_output
#
#   OR edit the CONFIG section below and run interactively.
#
# METADATA FILE FORMAT (tab-separated, with header)
#   Required columns: isolate, phenotype, genotype, farm, season
#   Optional but recommended: ST, plasmid
#   isolate values must match the isolate column in coverage-matrix files.
#
# DISCORDANCE CLASSIFICATION
#   g+t+  : ARG present,  phenotype resistant   (concordant resistant)
#   g+t-  : ARG present,  phenotype susceptible (silent ARG — gene without R)
#   g-t+  : ARG absent,   phenotype resistant   (mystery R — R without gene)
#   g-t-  : ARG absent,   phenotype susceptible (concordant susceptible)
#
#   "Phenotype resistant" is inferred per-trait: if the trait name (from the
#   folder) matches a resistance pattern in the phenotype column.
#   Adjust PHENOTYPE_MATCH_FN below if your naming differs.
#
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(purrr)
  library(stringr)
})

# ============================================================================ #
# CONFIG — edit here or pass as command-line args
# ============================================================================ #
args <- commandArgs(trailingOnly = TRUE)

parse_arg <- function(flag, default = NULL) {
  idx <- which(args == flag)
  if (length(idx) > 0 && idx < length(args)) return(args[idx + 1])
  return(default)
}

PER_GENE_DIR <- parse_arg("--per-gene-dir", "per_gene_files")
METADATA_FILE <- parse_arg("--metadata",    "isolate_metadata.tsv")
OUTDIR        <- parse_arg("--outdir",      "collated_output")

dir.create(OUTDIR, recursive = TRUE, showWarnings = FALSE)

cat("=== 02_collate_and_filter.R ===\n")
cat("PER_GENE_DIR :", PER_GENE_DIR, "\n")
cat("METADATA     :", METADATA_FILE, "\n")
cat("OUTDIR       :", OUTDIR, "\n\n")

# ============================================================================ #
# HELPER: does an isolate's phenotype match this trait?
#
# Strategy: the trait name encodes the resistance pattern tested (e.g.
# "SMN_TET_resistant", "AMP_resistant"). We check if any resistance token
# from the trait name is found in the isolate's phenotype string.
#
# Edit this function if your trait naming convention differs.
# ============================================================================ #
phenotype_matches_trait <- function(phenotype_vec, trait_name) {
  # Normalise trait name: extract alphabetic tokens, upper-case
  # e.g. "SMN_TET_resistant" -> c("SMN","TET")
  # e.g. "AMP_CHL_SMN" -> c("AMP","CHL","SMN")
  tokens <- str_extract_all(trait_name, "[A-Za-z]{2,}")[[1]] |>
    str_to_upper() |>
    # remove generic words unlikely to be drug abbreviations
    setdiff(c("RESISTANT", "RESISTANCE", "TRAIT", "GENE", "POSITIVE",
              "NEGATIVE", "TRUE", "FALSE"))

  if (length(tokens) == 0) {
    warning("Could not extract drug tokens from trait name: ", trait_name)
    return(rep(NA, length(phenotype_vec)))
  }

  # An isolate's phenotype "matches" if its phenotype string contains
  # ANY of the trait tokens. Adjust to ALL if you want strict matching.
  pattern <- paste(tokens, collapse = "|")
  str_detect(str_to_upper(phenotype_vec), pattern)
}

# ============================================================================ #
# STEP 1: Read metadata
# ============================================================================ #
cat("Reading metadata...\n")
metadata <- read_tsv(METADATA_FILE, show_col_types = FALSE)

required_meta_cols <- c("isolate", "phenotype", "genotype", "farm", "season")
missing <- setdiff(required_meta_cols, names(metadata))
if (length(missing) > 0) {
  stop("Metadata missing required columns: ", paste(missing, collapse = ", "))
}

cat("  Isolates in metadata:", nrow(metadata), "\n\n")

# ============================================================================ #
# STEP 2: Parse per-gene TSV files
#
# Each file has three blocks separated by blank lines:
#   ## scoary2_stats     -> header row + one data row (the gene's scoary2 stats)
#   ## per_isolate_coverage -> header (isolate, gene) + per-isolate rows
#   ## metadata          -> key-value pairs (trait, gene, fisher_q, empirical_p)
# ============================================================================ #
cat("Discovering per-gene TSV files in:", PER_GENE_DIR, "\n")
gene_files <- list.files(PER_GENE_DIR, pattern = "__.*\\.tsv$", full.names = TRUE)
cat("  Files found:", length(gene_files), "\n\n")

if (length(gene_files) == 0) {
  stop("No per-gene TSV files found in: ", PER_GENE_DIR,
       "\nCheck that 01_extract_per_gene.sh ran successfully.")
}

parse_gene_file <- function(filepath) {
  lines <- readLines(filepath)

  # ---- identify block boundaries ----
  block_starts <- which(str_starts(lines, "## "))
  block_names  <- str_remove(lines[block_starts], "^## ")

  get_block_lines <- function(name) {
    idx <- which(block_names == name)
    if (length(idx) == 0) return(character(0))
    start <- block_starts[idx] + 1
    end   <- if (idx < length(block_starts)) block_starts[idx + 1] - 1 else length(lines)
    # strip trailing blank lines
    block <- lines[start:end]
    block[nchar(trimws(block)) > 0]
  }

  # ---- scoary2 stats (single row) ----
  stats_lines <- get_block_lines("scoary2_stats")
  scoary_stats <- tryCatch(
    read_tsv(I(paste(stats_lines, collapse = "\n")), show_col_types = FALSE),
    error = function(e) {
      warning("Could not parse scoary2_stats block in: ", filepath)
      tibble()
    }
  )

  # ---- per-isolate coverage ----
  cov_lines <- get_block_lines("per_isolate_coverage")
  coverage <- tryCatch(
    read_tsv(I(paste(cov_lines, collapse = "\n")), show_col_types = FALSE),
    error = function(e) {
      warning("Could not parse per_isolate_coverage block in: ", filepath)
      tibble(isolate = character())
    }
  )

  # ---- file_metadata block (key-value) ----
  # Script 01 writes this block as "## file_metadata".
  # We try that name first, then fall back to the old "## metadata" name.
  meta_lines <- get_block_lines("file_metadata")
  if (length(meta_lines) == 0) meta_lines <- get_block_lines("metadata")

  meta_kv <- if (length(meta_lines) > 0) {
    # Lines are "key<TAB>value"; split on the first tab only
    kv <- str_split_fixed(meta_lines, "\t", 2)
    kv[, 1] <- str_trim(kv[, 1])
    kv[, 2] <- str_trim(kv[, 2])
    setNames(as.list(kv[, 2]), kv[, 1])
  } else {
    # Fallback: derive context from the filename itself.
    # Script 01 names files: <run>__<analysis_type>__<trait>__<gene>.tsv
    fname  <- sub(".tsv", "", basename(filepath), fixed = TRUE)
    parts  <- str_split(fname, "__")[[1]]
    list(
      run_folder    = if (length(parts) >= 1) parts[1] else NA_character_,
      analysis_type = if (length(parts) >= 2) parts[2] else NA_character_,
      trait         = if (length(parts) >= 3) parts[3] else NA_character_,
      gene          = if (length(parts) >= 4) paste(parts[4:length(parts)], collapse = "__")
                      else NA_character_,
      fisher_q      = NA_real_,
      empirical_p   = NA_real_
    )
  }

  # Return with renamed fields:
  #   run_folder    -> original_folder   (the scoary2 run directory name)
  #   analysis_type -> evaluation        (what type of analysis was run)
  #   trait                              (e.g. AMP, TET, Multidrug)
  #   gene                               (e.g. floR, TEM_1)
  list(
    original_folder = meta_kv[["run_folder"]],
    evaluation      = meta_kv[["analysis_type"]],
    trait           = meta_kv[["trait"]],
    gene            = meta_kv[["gene"]],
    fisher_q        = as.numeric(meta_kv[["fisher_q"]]),
    empirical_p     = as.numeric(meta_kv[["empirical_p"]]),
    scoary_stats    = scoary_stats,
    coverage        = coverage
  )
}

cat("Parsing per-gene files...\n")
parsed <- map(gene_files, parse_gene_file)
cat("  Parsed:", length(parsed), "files\n\n")

# ============================================================================ #
# STEP 3: Build long table — one row per (isolate × gene)
# ============================================================================ #
cat("Building long table...\n")

build_long_row <- function(p) {
  if (nrow(p$coverage) == 0) return(tibble())

  gene_col <- names(p$coverage)[2]   # second column = gene presence/absence

  p$coverage |>
    rename(gene_presence = all_of(gene_col)) |>
    mutate(
      original_folder = p$original_folder,
      evaluation      = p$evaluation,
      trait           = p$trait,
      gene            = p$gene,
      fisher_q        = p$fisher_q,
      empirical_p     = p$empirical_p,
      # pull scoary2 contingency counts if available
      g_plus_t_plus  = if ("g+t+" %in% names(p$scoary_stats)) p$scoary_stats[["g+t+"]] else NA_real_,
      g_plus_t_minus = if ("g+t-" %in% names(p$scoary_stats)) p$scoary_stats[["g+t-"]] else NA_real_,
      g_minus_t_plus = if ("g-t+" %in% names(p$scoary_stats)) p$scoary_stats[["g-t+"]] else NA_real_,
      g_minus_t_minus= if ("g-t-" %in% names(p$scoary_stats)) p$scoary_stats[["g-t-"]] else NA_real_,
      odds_ratio     = if ("odds_ratio"  %in% names(p$scoary_stats)) p$scoary_stats[["odds_ratio"]]  else NA_real_,
      product        = if ("Product"     %in% names(p$scoary_stats)) p$scoary_stats[["Product"]]     else NA_character_,
      resistance_class = if ("Resistance" %in% names(p$scoary_stats)) p$scoary_stats[["Resistance"]] else NA_character_
    ) |>
    # isolate column must be character for joining
    mutate(isolate = as.character(isolate))
}

long_raw <- map_dfr(parsed, build_long_row)
cat("  Rows (isolate × gene):", nrow(long_raw), "\n")

# ============================================================================ #
# STEP 4: Join with metadata
# ============================================================================ #
cat("Joining with metadata...\n")

metadata <- metadata |> mutate(isolate = as.character(isolate))

long <- long_raw |>
  left_join(metadata, by = "isolate")

n_unmatched <- sum(is.na(long$phenotype))
if (n_unmatched > 0) {
  warning(n_unmatched, " rows had no match in metadata (isolate IDs may differ)")
}

# ============================================================================ #
# STEP 5: Classify discordance per row
#
# gene_presence: 1 = gene present, 0 = absent  (from coverage matrix)
# phenotype_resistant: TRUE if isolate's phenotype matches the trait
# ============================================================================ #
cat("Classifying discordance...\n")

long <- long |>
  group_by(trait) |>
  mutate(
    phenotype_resistant = phenotype_matches_trait(phenotype, unique(trait))
  ) |>
  ungroup() |>
  mutate(
    ARG_present = as.integer(gene_presence),
    discordance_class = case_when(
      is.na(phenotype_resistant) | is.na(ARG_present) ~ NA_character_,
      ARG_present == 1 & phenotype_resistant  ~ "g+t+",
      ARG_present == 1 & !phenotype_resistant ~ "g+t-",
      ARG_present == 0 & phenotype_resistant  ~ "g-t+",
      ARG_present == 0 & !phenotype_resistant ~ "g-t-",
      TRUE ~ NA_character_
    )
  )

cat("  Discordance class counts:\n")
print(count(long, discordance_class))
cat("\n")

# ============================================================================ #
# STEP 6: Write output files
# ============================================================================ #
cat("Writing output files to:", OUTDIR, "\n")

# Columns to explicitly drop — these are intermediate/redundant:
#   gene_presence    : raw 0/1 from coverage matrix, superseded by ARG_present
#   is_resistant     : isolate-level flag from script 00 metadata, redundant
#                      with phenotype_resistant (which is per gene-trait pair)
#   has_ARG          : isolate-level flag from script 00, redundant with ARG_present
#   isolate_discordance : isolate-level summary from script 00, superseded by
#                         discordance_class which is per (isolate x gene) pair
drop_cols <- intersect(
  c("gene_presence", "is_resistant", "has_ARG", "isolate_discordance"),
  names(long)
)
long <- long |> select(-all_of(drop_cols))

# Define final column order explicitly.
# Any column not listed here is dropped (use everything() if you want to keep all).
col_order <- c(
  # isolate identity
  "isolate",
  # analytical context
  "original_folder", "evaluation",
  # what gene/trait was tested
  "trait", "gene", "product", "resistance_class",
  # THE KEY OUTPUT: discordance classification
  #   g+t+ : gene present,  phenotype resistant   (concordant R)
  #   g+t- : gene present,  phenotype susceptible (silent ARG)
  #   g-t+ : gene absent,   phenotype resistant   (mystery resistance)
  #   g-t- : gene absent,   phenotype susceptible (concordant S)
  "discordance_class",
  # the two components that determine discordance_class
  "ARG_present",        # 1/0 from coverage matrix
  "phenotype_resistant",# TRUE/FALSE: does this isolate's phenotype match the trait
  # isolate-level metadata
  "phenotype", "genotype", "farm", "season",
  # optional columns (only included if present in data)
  intersect(c("ST", "plasmid"), names(long)),
  # scoary2 association statistics
  "fisher_q", "empirical_p", "odds_ratio",
  # scoary2 contingency table counts (gene-level, same value repeated per isolate)
  "g_plus_t_plus", "g_plus_t_minus", "g_minus_t_plus", "g_minus_t_minus"
)
# Keep only columns that actually exist in the data
col_order <- intersect(col_order, names(long))

long_out <- long |> select(all_of(col_order))

# Master — all rows
write_tsv(long_out, file.path(OUTDIR, "master_long.tsv"))
cat("  master_long.tsv             :", nrow(long_out), "rows\n")

# All discordant rows (g+t- OR g-t+)
discordant_all <- long_out |> filter(discordance_class %in% c("g+t-", "g-t+"))
write_tsv(discordant_all, file.path(OUTDIR, "discordant_all.tsv"))
cat("  discordant_all.tsv          :", nrow(discordant_all), "rows\n")

# g+t- only: ARG present, phenotype susceptible (silent ARGs)
gplus_tminus <- long_out |> filter(discordance_class == "g+t-")
write_tsv(gplus_tminus, file.path(OUTDIR, "discordant_gplus_tminus.tsv"))
cat("  discordant_gplus_tminus.tsv :", nrow(gplus_tminus), "rows\n")

# g-t+ only: phenotype resistant, no ARG detected (mystery resistance)
gminus_tplus <- long_out |> filter(discordance_class == "g-t+")
write_tsv(gminus_tplus, file.path(OUTDIR, "discordant_gminus_tplus.tsv"))
cat("  discordant_gminus_tplus.tsv :", nrow(gminus_tplus), "rows\n")

cat("\n=== Done ===\n")
cat("Finished:", format(Sys.time()), "\n")