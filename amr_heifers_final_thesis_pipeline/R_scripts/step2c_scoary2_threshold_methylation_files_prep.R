#may 10th 2026

library(tidyverse)

args <- commandArgs(trailingOnly = TRUE)

working_dir_path <- args[1] 
methylation_file <- args[2]

#set working dir - output files are written here
setwd(working_dir_path)
message("output dir: ", working_dir_path)

message("Loading data files...")
# ── input ─────────────────────────────────────────────────────────────────────
methylation_data <- read_tsv(
  methylation_file,
  show_col_types = FALSE
)

# ── check for missing promoter-isolate combinations ───────────────────────────
n_isolates  <- n_distinct(methylation_data$isolate)
n_genes     <- n_distinct(methylation_data$gene)
n_obs       <- nrow(methylation_data)
n_expected  <- n_isolates * n_genes

cat("Isolates:", n_isolates, "\n")
cat("Unique promoters:", n_genes, "\n")
cat("Observed rows:", n_obs, "\n")
cat("Expected rows (if complete):", n_expected, "\n")
cat("Missing combinations:", n_expected - n_obs, "\n\n")

# ── identify which combinations are missing ───────────────────────────────────
complete_grid <- expand_grid(
  isolate = unique(methylation_data$isolate),
  gene    = unique(methylation_data$gene)
)

missing <- complete_grid %>%
  anti_join(methylation_data, by = c("isolate", "gene"))

if (nrow(missing) > 0) {
  cat("Missing promoter-isolate combinations:\n")
  print(missing)
  cat("\n")
}

methylation_traits <- methylation_data %>%
  mutate(methylated = as.integer(n_methylated_GATC >= 2)) %>%
  select(isolate, gene, methylated) %>%
  # if a gene has multiple promoters per isolate, take the max
  # (1 if ANY promoter is methylated, 0 if none are)
  group_by(isolate, gene) %>%
  summarise(methylated = max(methylated), .groups = "drop") %>%
  pivot_wider(
    names_from  = gene,
    values_from = methylated,
    names_glue  = "{gene}_methylated"
  ) %>%
  arrange(isolate) %>%
  rename(Projektnummern = isolate)

# ── sanity check ──────────────────────────────────────────────────────────────
cat("Output dimensions:", nrow(methylation_traits), "isolates x",
    ncol(methylation_traits) - 1, "promoters\n")
cat("NA count per column (should match missing combinations above):\n")
print(colSums(is.na(methylation_traits)))

# ── write output ──────────────────────────────────────────────────────────────
# write NA explicitly so scoary2 recognises missing values
write_csv(methylation_traits,
          "./methylation_traits.csv",
          na = "NA")
message("done - threshold_methylation_traits.csv written to ", working_dir_path)