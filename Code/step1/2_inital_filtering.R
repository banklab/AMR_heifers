#!/usr/bin/env Rscript
# =============================================================================
# 01_prevalence_turnover.R
#
# Purpose : AMR prevalence and seasonal resistance turnover in paired E. coli
#           isolates (Schmid et al. phenotypic dataset, Frühling vs Herbst).
# Author  : [you]
# Created : 2026-04-21   Annotated: 2026-10-31
#
# Usage   : Rscript 01_prevalence_turnover.R <working_dir> <amr_csv>
#   <working_dir>  directory to run in; all outputs written relative to it
#   <amr_csv>      path to the phenotypic datasheet (Datenblatt_filtered.csv)
#
# Outputs (under <working_dir>):
#   step1_prevalence_initial_filtering/combo_counts.tsv
#   step1_prevalence_initial_filtering/euler_venn_diagram.pdf
#   step1_prevalence_initial_filtering/turnover_plots/turnover_farm_<ID>.pdf
#
# NOTE: the original script set the working directory and read the CSV from
# hardcoded local paths AFTER reading commandArgs, which overrode the
# arguments. Those two lines are now driven by the arguments instead. No
# analysis logic was changed.
# =============================================================================

# --- command-line arguments --------------------------------------------------
# Supplied positionally by the SLURM job script.
args <- commandArgs(trailingOnly = TRUE)

# Fail loudly and immediately if the job was submitted without both arguments,
# rather than dying later with an obscure file-not-found.
if (length(args) < 2) {
  stop("Usage: Rscript 01_prevalence_turnover.R <working_dir> <amr_csv>",
       call. = FALSE)
}

working_dir_path <- args[1]   # directory to run in / write outputs to
amr_cows_df_path <- args[2]   # phenotypic datasheet (CSV)

# Check the inputs exist before doing any work.
if (!dir.exists(working_dir_path)) {
  stop("Working directory does not exist: ", working_dir_path, call. = FALSE)
}
if (!file.exists(amr_cows_df_path)) {
  stop("Input CSV not found: ", amr_cows_df_path, call. = FALSE)
}

# Resolve the CSV path to an absolute path BEFORE setwd(), so a relative path
# passed on the command line still resolves correctly afterwards.
amr_cows_df_path <- normalizePath(amr_cows_df_path)

setwd(working_dir_path)

# Echo the resolved configuration into the SLURM .out log — makes a finished
# job self-documenting and reproducible after the fact.
message("Working directory : ", getwd())
message("Input CSV         : ", amr_cows_df_path)
message("R version         : ", R.version.string)

# --- packages ----------------------------------------------------------------
# Install once interactively on the login node instead (see the .sh header).
required_packages <- c("tidyverse", "eulerr")
missing_packages  <- required_packages[!required_packages %in% rownames(installed.packages())]
if (length(missing_packages) > 0) {
  stop("Missing R packages: ", paste(missing_packages, collapse = ", "),
       "\nInstall them on the login node into R_LIBS_USER before submitting.",
       call. = FALSE)
}

library(tidyverse)   # dplyr/tidyr/ggplot2/purrr — filtering, reshaping, plots
library(eulerr)      # area-proportional Euler diagrams

# --- output directories ------------------------------------------------------
OUTPUT_DIR   <- "./step1_prevalence_initial_filtering"      # tables + euler pdf
TURNOVER_DIR <- file.path(OUTPUT_DIR, "turnover_plots")     # one png per farm

dir.create(OUTPUT_DIR,   showWarnings = FALSE, recursive = TRUE)
dir.create(TURNOVER_DIR, showWarnings = FALSE, recursive = TRUE)

# --- load data ---------------------------------------------------------------
amr_cows_df <- read.csv(amr_cows_df_path)

# Row 1 of the datasheet is an English annotation row, not an observation.
amr_cows_df <- amr_cows_df[-1, ]
rownames(amr_cows_df) <- NULL   # reset row numbering after the drop


# =============================================================================
# PREVALENCE
# =============================================================================

# Isolates flagged to be sent for susceptibility testing (expect n = 965).
sent_for_testing <- amr_cows_df %>%
  filter(grepl("ja", Zur.Resistenztestung.senden, ignore.case = TRUE))

# Of those, the ones that actually returned a result (expect n = 954).
successfully_sent_for_testing <- sent_for_testing %>%
  filter(grepl("ja", Resultat_Resi, ignore.case = TRUE))

# Animals with a successfully tested isolate at BOTH timepoints (spring+autumn).
# Keeping only paired animals is what makes the turnover comparison valid.
paired_ids <- successfully_sent_for_testing %>%
  group_by(Tiername) %>%
  summarise(n_seasons = n_distinct(Beprobungszeitpunkt), .groups = "drop") %>%
  filter(n_seasons == 2) %>%
  pull(Tiername)

# Restrict the dataset to those paired animals (expect n = 880 isolates).
paired_isolates <- successfully_sent_for_testing %>%
  filter(Tiername %in% paired_ids)

# Sanity checks, printed to the log: total isolates, split by season, and
# confirmation that every animal contributes exactly two isolates.
nrow(paired_isolates)
count(paired_isolates, Beprobungszeitpunkt)

paired_isolates %>%
  count(Tiername) %>%
  count(n, name = "n_animals")


# Spring-only subset, restricted to animals recorded as present in spring (440).
spring_filtered_tested_successful_present_in_both <- paired_isolates %>%
  filter(
    (grepl("ja", Anwesend.Frühling, ignore.case = TRUE)),
    (grepl("Frühling", Beprobungszeitpunkt, ignore.case = TRUE)))

# Autumn-only subset, same logic (440).
herbst_filtered_tested_successful_present_in_both <- paired_isolates %>%
  filter(
    (grepl("ja", Anwesend.Herbst, ignore.case = TRUE)),
    (grepl("Herbst", Beprobungszeitpunkt, ignore.case = TRUE)))


# Helper: subset to one season, then split into a named list of per-farm
# data frames (names = Farm_ID), so farms can be looked up by ID later.
split_by_farm <- function(df, season_pattern) {
  df %>%
    filter(grepl(season_pattern, Beprobungszeitpunkt, ignore.case = TRUE)) %>%
    group_by(Farm_ID) %>%
    group_split() %>%
    setNames(
      df %>%
        filter(grepl(season_pattern, Beprobungszeitpunkt, ignore.case = TRUE)) %>%
        pull(Farm_ID) %>%
        unique() %>%
        sort()
    )
}

# One per-farm list per season.
fruhling_farm_list <- split_by_farm(paired_isolates, "Frühling")
herbst_farm_list   <- split_by_farm(paired_isolates, "Herbst")

# --- per-isolate indicator columns (0/1) -------------------------------------
# Resi_count = number of drugs the isolate is resistant to
# Multidrug  = MDR flag from the datasheet (1 = MDR, 0 = not MDR)
paired_isolates$Susceptible              <- ifelse(paired_isolates$Resi_count == 0, 1, 0)
paired_isolates$Resistant                <- ifelse(paired_isolates$Resi_count >  0, 1, 0)
paired_isolates$Resistant.to.more.than.1 <- ifelse(paired_isolates$Resi_count >  1, 1, 0)
paired_isolates$MDR                      <- ifelse(paired_isolates$Multidrug  >  0, 1, 0)

# Every isolate must be either susceptible or resistant — never both, never
# neither — and the two source columns must be complete.
stopifnot(all(paired_isolates$Susceptible + paired_isolates$Resistant == 1))
stopifnot(!any(is.na(paired_isolates$Resi_count)), !any(is.na(paired_isolates$Multidrug)))

# Denominators for the percentages in the results table.
n_spring <- sum(grepl("Frühling", paired_isolates$Beprobungszeitpunkt, ignore.case = TRUE))
n_autumn <- sum(grepl("Herbst",   paired_isolates$Beprobungszeitpunkt, ignore.case = TRUE))
n_total  <- nrow(paired_isolates)

# Guards against an isolate matching neither season pattern (e.g. an encoding
# problem mangling "Frühling") — would silently deflate n_spring otherwise.
stopifnot(n_spring + n_autumn == n_total)

# Helper: build one row of the prevalence table for a given 0/1 outcome column,
# with a Fisher exact test of spring vs autumn.
# The 2x2 is built as season (rows) x outcome (cols) via table(), so manual
# mis-ordering is impossible; explicit factor levels force both 0 and 1 to
# appear even when a cell is empty, which would otherwise collapse the matrix
# and error out.
make_row <- function(outcome_col, label) {
  tab <- table(
    season  = factor(ifelse(grepl("Frühling", paired_isolates$Beprobungszeitpunkt,
                                  ignore.case = TRUE), "Spring", "Autumn"),
                     levels = c("Spring", "Autumn")),
    outcome = factor(paired_isolates[[outcome_col]], levels = c(0, 1))
  )

  spring_n <- tab["Spring", "1"]   # resistant (outcome = 1) in spring
  autumn_n <- tab["Autumn", "1"]   # resistant (outcome = 1) in autumn
  total_n  <- spring_n + autumn_n
  p        <- fisher.test(tab)$p.value

  # Format as "count (percent%)" per season, with the p-value truncated at
  # <0.001 rather than reported to an implausible number of decimals.
  data.frame(
    Measure = label,
    Spring  = sprintf("%d (%.1f%%)", spring_n, 100 * spring_n / n_spring),
    Autumn  = sprintf("%d (%.1f%%)", autumn_n, 100 * autumn_n / n_autumn),
    P.value = ifelse(p < 0.001, "<0.001", sprintf("%.3f", p)),
    Total   = sprintf("%d (%.1f%%)", total_n, 100 * total_n / n_total),
    stringsAsFactors = FALSE
  )
}

# Assemble the prevalence table: a header row of raw counts, then one row per
# resistance definition (any resistance / >1 drug / MDR).
results_table <- rbind(
  data.frame(
    Measure = "Number of isolates (animals present in spring and autumn, isolates successfully tested)",
    Spring = as.character(n_spring), Autumn = as.character(n_autumn),
    P.value = "", Total = as.character(n_total), stringsAsFactors = FALSE
  ),
  make_row("Resistant",                "Prevalence of isolates exhibiting resistance"),
  make_row("Resistant.to.more.than.1", "Prevalence of isolates exhibiting resistance to more than 1 drug"),
  make_row("MDR",                      "Prevalence of isolates exhibiting multidrug resistance")
)

print(results_table, row.names = FALSE)


# =============================================================================
# TURNOVER — per-farm heatmap of resistance gained/lost/persisting
# =============================================================================

plot_resistance_changes <- function(farm_id) {
  # Pull the same farm out of both season lists and tag the season.
  farm_fruhling <- fruhling_farm_list[[farm_id]] %>% mutate(season = "Frühling")
  farm_herbst   <- herbst_farm_list[[farm_id]]   %>% mutate(season = "Herbst")

  # Only animals sampled in both seasons can show a change.
  shared_animals <- intersect(farm_fruhling$Tiername, farm_herbst$Tiername)

  # Long format: one row per animal x antibiotic x season.
  combined <- bind_rows(farm_fruhling, farm_herbst) %>%
    filter(Tiername %in% shared_animals) %>%
    pivot_longer(
      cols = AMO:TIG,          # the block of antibiotic result columns
      names_to = "antibiotic",
      values_to = "result"
    )

  # Widen back to one row per animal x antibiotic with a spring and an autumn
  # column, then classify the spring -> autumn transition.
  changes <- combined %>%
    select(Tiername, antibiotic, result, season) %>%
    pivot_wider(names_from = season, values_from = result) %>%
    mutate(
      changed = case_when(
        Frühling == "R" & Herbst != "R" ~ "loss",         # R in spring, not in autumn
        Frühling != "R" & Herbst == "R" ~ "gain",         # not R in spring, R in autumn
        Frühling == "R" & Herbst == "R" ~ "persistence",  # R at both timepoints
        Frühling == "S" & Herbst == "S" ~ "susceptible"   # S at both (not plotted)
      )
    )

  # Attach the classification back onto the long data for plotting.
  combined <- combined %>%
    left_join(changes %>% select(Tiername, antibiotic, changed),
              by = c("Tiername", "antibiotic"))

  # Tile plot: animals on x, antibiotics on y, fill = transition type.
  # Filtered to resistant observations plus any gain/loss, so the susceptible
  # background does not swamp the figure.
  ggplot(combined %>% filter(result == "R" | changed %in% c("loss", "gain")),
         aes(x = as.character(Tiername), y = antibiotic, fill = changed)) +
    geom_tile(color = "white", linewidth = 0.5) +
    scale_fill_manual(values = c(
      "persistence" = "tomato",     # resistant in both — red
      "gain"        = "orange",     # new resistance — orange
      "loss"        = "steelblue",  # lost resistance — blue
      "susceptible" = "grey90"      # not resistant — grey
    )) +
    labs(
      title = paste("Isolate Resistance Changes per Heifer: Spring vs Fall — Farm", farm_id),
      x = "Animal ID",
      y = "Antibiotic",
      fill = "Change"
    ) +
    theme_minimal(base_size = 14) +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
}

# Every farm present in the paired dataset.
all_farm_ids <- unique(paired_isolates$Farm_ID)

# Build one plot object per farm, named by farm ID.
plot_list <- map(all_farm_ids, plot_resistance_changes) %>%
  setNames(all_farm_ids)

# Interactive-only: print all plots to screen instead of saving.
# walk(plot_list, print)

# Save one PDF per farm. Farm IDs are sanitised so they are safe in filenames.
# PDF rather than PNG: the pdf() device needs no X11/cairo, so this runs on a
# headless compute node. Vector output also scales cleanly for the thesis.
iwalk(plot_list, function(p, farm_id) {
  ggsave(
    filename = file.path(TURNOVER_DIR,
                         paste0("turnover_farm_", gsub("[^A-Za-z0-9_-]", "_", farm_id), ".pdf")),
    plot = p, width = 12, height = 7, device = "pdf"
  )
})


# =============================================================================
# ANTIBIOTIC RESISTANCE COMBINATIONS
# =============================================================================

# Keep only the isolate ID and the antibiotic result columns.
isolates_and_antibiotics <- paired_isolates %>%
  select(Projektnummern, AMO:TIG)

# Recode results to numeric: S -> 0, R -> 1, anything else (e.g. "I") -> NA.
# Intermediate is deliberately NOT counted as resistant here.
isolates_and_antibiotics <- isolates_and_antibiotics %>%
  mutate(across(AMO:TIG, ~ case_when(
    . == "S" ~ 0,
    . == "R" ~ 1,
    TRUE ~ NA_real_
  )))

# For each isolate, collapse the names of all drugs it is resistant to into a
# single "DRUG + DRUG" string — its resistance phenotype.
combos <- isolates_and_antibiotics %>%
  rowwise() %>%
  mutate(
    combo = paste(
      names(across(AMO:TIG))[which(c(across(AMO:TIG)) == 1)],
      collapse = " + "
    )
  ) %>%
  ungroup()

# Isolates resistant to nothing produce an empty string — label them.
combos <- combos %>%
  mutate(combo = ifelse(combo == "", "susceptible", combo))

# Frequency table of phenotypes, most common first.
combo_counts <- combos %>%
  group_by(combo) %>%
  summarise(n_isolates = n(), .groups = "drop") %>%
  mutate(percent = round(100 * n_isolates / nrow(combos), 1)) %>%
  arrange(desc(n_isolates))

# Append a totals row. Percentages are summed AFTER rounding so the column
# adds up to what is actually printed (may land on 99.9 or 100.1; ceiling
# forces the displayed total to 100).
combo_counts <- combo_counts %>%
  bind_rows(data.frame(
    combo      = "Total",
    n_isolates = sum(combo_counts$n_isolates),
    percent    = ceiling(sum(combo_counts$percent))
  ))

combo_counts

# Write the phenotype frequency table (TSV, with header, unquoted).
write.table(combo_counts,
            file = file.path(OUTPUT_DIR, "combo_counts.tsv"),
            sep = "\t", row.names = FALSE, col.names = TRUE, quote = FALSE)


# =============================================================================
# EULER DIAGRAM — overlap of the three most frequent resistances
# =============================================================================

comboZ <- combos %>% mutate(isolate_id = row_number())

# Isolate IDs resistant to each drug of interest.
smn_ids <- comboZ %>% filter(SMN == 1) %>% pull(Projektnummern)   # streptomycin
tet_ids <- comboZ %>% filter(TET == 1) %>% pull(Projektnummern)   # tetracycline
amp_ids <- comboZ %>% filter(AMP == 1) %>% pull(Projektnummern)   # ampicillin
chl_ids <- comboZ %>% filter(CHL == 1) %>% pull(Projektnummern)   # chloramphenicol (not plotted)

venn_list <- list(
  SMN = smn_ids,
  TET = tet_ids,
  AMP = amp_ids
)

# Area-proportional Euler fit (circles) of the three sets.
fit <- euler(venn_list, shape = "circle")

# Draw to the active device (interactive use).
plot(fit,
     quantities = list(type = c("counts", "percent"), cex = 1.0),
     fills = list(fill = c("#0A2F57", "#2E86C1", "#AED6F1"), alpha = 0.75),
     edges = list(col = "black", lwd = 1.5),
     labels = list(cex = 1.3))

# Same plot written to PDF (vector, for the thesis figure).
pdf(file.path(OUTPUT_DIR, "euler_venn_diagram.pdf"), width = 7, height = 7)
plot(fit,
     quantities = list(type = c("counts", "percent"), cex = 1.0),
     fills = list(fill = c("#0A2F57", "#2E86C1", "#AED6F1"), alpha = 0.75),
     edges = list(col = "black", lwd = 1.5),
     labels = list(cex = 1.3))
dev.off()

message("Done. Outputs written to ", normalizePath(OUTPUT_DIR))