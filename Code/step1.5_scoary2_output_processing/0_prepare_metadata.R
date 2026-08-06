#!/usr/bin/env Rscript
# =============================================================================
# Script 0: 00_prepare_metadata.R
#
# PURPOSE
#   Reads your isolate metadata (the table in the image / your source CSV),
#   validates it, standardises column names and values, and writes a clean
#   metadata.tsv ready for 02_collate_and_filter.R.
#
# INPUT FORMAT
#   CSV or TSV with columns (order doesn't matter, names flexible):
#     isolate / Isolate / ID
#     plasmid / Plasmid
#     ST      / st / sequence_type
#     season  / Season
#     farm    / Farm
#     phenotype / Phenotype / resistance_phenotype
#     genotype  / Genotype  / ARG / ARG_status
#
# USAGE
#   Rscript 00_prepare_metadata.R \
#       --input  /path/to/raw_metadata.csv \
#       --outdir /path/to/output \
#       [--sep   comma]    # "comma" (default) or "tab"
#
# OUTPUT
#   <outdir>/isolate_metadata.tsv   — clean metadata for downstream scripts
#   <outdir>/metadata_summary.txt   — quick sanity check printout
# =============================================================================
setwd("/Users/amoriki/Desktop/Code/MSc/Thesis/Code")

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
})

# --------------------------------------------------------------------------- #
# Argument parsing
# --------------------------------------------------------------------------- #
args <- commandArgs(trailingOnly = TRUE)
parse_arg <- function(flag, default = NULL) {
  idx <- which(args == flag)
  if (length(idx) > 0 && idx < length(args)) return(args[idx + 1])
  default
}

INPUT  <- parse_arg("--input",  "essential_info_isolates.txt")
OUTDIR <- parse_arg("--outdir", "collated_output")
SEP    <- parse_arg("--sep",    "tab")

dir.create(OUTDIR, recursive = TRUE, showWarnings = FALSE)

cat("=== 00_prepare_metadata.R ===\n")
cat("INPUT  :", INPUT,  "\n")
cat("OUTDIR :", OUTDIR, "\n")
cat("SEP    :", SEP,    "\n\n")

# --------------------------------------------------------------------------- #
# Read raw file
# --------------------------------------------------------------------------- #
delim <- if (SEP == "tab") "\t" else ","
raw <- read_delim(INPUT, delim = delim, show_col_types = FALSE,
                  name_repair = "minimal")

cat("Raw dimensions:", nrow(raw), "rows x", ncol(raw), "cols\n")
cat("Raw column names:", paste(names(raw), collapse = ", "), "\n\n")

# --------------------------------------------------------------------------- #
# Normalise column names
# Map flexible input names -> canonical names
# --------------------------------------------------------------------------- #
name_map <- c(
  # isolate
  "isolate"              = "isolate",
  "Isolate"              = "isolate",
  "ID"                   = "isolate",
  "id"                   = "isolate",
  "sample"               = "isolate",
  "Sample"               = "isolate",
  # plasmid
  "plasmid"              = "plasmid",
  "Plasmid"              = "plasmid",
  "plasmid_type"         = "plasmid",
  # ST
  "ST"                   = "ST",
  "st"                   = "ST",
  "sequence_type"        = "ST",
  "SequenceType"         = "ST",
  # season
  "season"               = "season",
  "Season"               = "season",
  "timepoint"            = "season",
  "Timepoint"            = "season",
  # farm
  "farm"                 = "farm",
  "Farm"                 = "farm",
  "farm_id"              = "farm",
  # phenotype
  "phenotype"            = "phenotype",
  "Phenotype"            = "phenotype",
  "resistance_phenotype" = "phenotype",
  "AMR_phenotype"        = "phenotype",
  # genotype
  "genotype"             = "genotype",
  "Genotype"             = "genotype",
  "ARG"                  = "genotype",
  "ARG_status"           = "genotype",
  "arg_status"           = "genotype"
)

# Apply mapping for columns that exist in the data
current_names <- names(raw)
new_names <- ifelse(current_names %in% names(name_map),
                    name_map[current_names],
                    current_names)
names(raw) <- new_names

cat("Normalised column names:", paste(names(raw), collapse = ", "), "\n\n")

# --------------------------------------------------------------------------- #
# Validate required columns
# --------------------------------------------------------------------------- #
required <- c("isolate", "phenotype", "genotype", "farm", "season")
missing  <- setdiff(required, names(raw))
if (length(missing) > 0) {
  stop("Missing required columns after name normalisation: ",
       paste(missing, collapse = ", "),
       "\nPlease check your input file or add to the name_map in this script.")
}

# --------------------------------------------------------------------------- #
# Standardise values
# --------------------------------------------------------------------------- #
meta <- raw |>
  mutate(
    # Ensure isolate is character (no trailing spaces)
    isolate  = str_trim(as.character(isolate)),

    # Standardise season: accept Frühling/Fruhling/spring -> "Fruhling"
    #                     Herbst/autumn/fall              -> "Herbst"
    season = case_when(
      str_to_lower(str_trim(season)) %in%
        c("frühling", "fruhling", "spring", "frühjahr") ~ "Fruhling",
      str_to_lower(str_trim(season)) %in%
        c("herbst", "autumn", "fall", "automne")        ~ "Herbst",
      TRUE ~ str_trim(season)   # keep as-is if unrecognised
    ),

    # Standardise genotype: anything meaning "has ARG" -> "ARG"
    #                       anything meaning "no ARG"  -> "no ARG"
    genotype = case_when(
      str_to_upper(str_trim(as.character(genotype))) %in%
        c("ARG", "YES", "TRUE", "1", "PRESENT", "POSITIVE") ~ "ARG",
      str_to_upper(str_trim(as.character(genotype))) %in%
        c("NO ARG", "NO", "FALSE", "0", "ABSENT", "NEGATIVE",
          "NOARG", "NONE") ~ "no ARG",
      TRUE ~ str_trim(as.character(genotype))
    ),

    # Standardise phenotype: trim whitespace, upper-case drug abbreviations
    phenotype = str_trim(phenotype),

    farm   = str_trim(as.character(farm)),
    plasmid = if ("plasmid" %in% names(raw)) str_trim(as.character(plasmid))
              else NA_character_,
    ST      = if ("ST"      %in% names(raw)) str_trim(as.character(ST))
              else NA_character_
  )

# --------------------------------------------------------------------------- #
# Add a binary discordance flag for quick reference
# (proper per-gene discordance is done in script 02, this is isolate-level)
# --------------------------------------------------------------------------- #
meta <- meta |>
  mutate(
    is_resistant     = phenotype != "pan-susceptible",
    has_ARG          = genotype == "ARG",
    isolate_discordance = case_when(
      is_resistant &  has_ARG ~ "concordant_R",
      !is_resistant & !has_ARG ~ "concordant_S",
      !is_resistant &  has_ARG ~ "g+t-",
      is_resistant  & !has_ARG ~ "g-t+"
    )
  )

# --------------------------------------------------------------------------- #
# Sanity check printout
# --------------------------------------------------------------------------- #
summary_file <- file.path(OUTDIR, "metadata_summary.txt")
sink(summary_file)
cat("=== Metadata Summary ===\n\n")
cat("Total isolates:", nrow(meta), "\n\n")

cat("--- By farm ---\n")
print(count(meta, farm))
cat("\n")

cat("--- By season ---\n")
print(count(meta, season))
cat("\n")

cat("--- By farm × season ---\n")
print(count(meta, farm, season))
cat("\n")

cat("--- By phenotype ---\n")
print(count(meta, phenotype) |> arrange(desc(n)))
cat("\n")

cat("--- By genotype ---\n")
print(count(meta, genotype))
cat("\n")

cat("--- Isolate-level discordance ---\n")
print(count(meta, isolate_discordance))
cat("\n")

cat("--- g-t+ isolates (phenotype R, no ARG detected) ---\n")
print(filter(meta, isolate_discordance == "g-t+") |>
  select(isolate, phenotype, farm, season, ST, plasmid))
cat("\n")

cat("--- g+t- isolates (ARG present, phenotype susceptible) ---\n")
print(filter(meta, isolate_discordance == "g+t-") |>
  select(isolate, phenotype, farm, season, ST, plasmid))
sink()

cat("Summary written to:", summary_file, "\n")
readLines(summary_file) |> cat(sep = "\n")

# --------------------------------------------------------------------------- #
# Write clean metadata
# --------------------------------------------------------------------------- #
out_path <- file.path(OUTDIR, "isolate_metadata.tsv")
write_tsv(meta, out_path)
cat("\nClean metadata written to:", out_path, "\n")
cat("=== Done ===\n")
