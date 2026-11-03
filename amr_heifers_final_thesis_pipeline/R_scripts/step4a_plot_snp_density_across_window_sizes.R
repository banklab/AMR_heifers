#!/usr/bin/env Rscript

#this script reads in the .snpden files from vcftools --SNPdensity at each window size, and plots the proportion of windows meeting a SNP density threshold (0 SNPs vs ≥1 SNPs) across window sizes.

library(dplyr)
library(ggplot2)

#command line args, positional: output dir first, input dir second
args <- commandArgs(trailingOnly = TRUE)
output_dir <- args[1] #directory to write output files
snpden_dir <- args[2] #directory containing .snpden files from vcftools --SNPdensity at each window size
setwd(snpden_dir)

#read every file in the snpden dir and row-bind them, tagging each with its window size
#window size is recovered from the filename by stripping the prefix and the .snpden suffix
files_snpden <- list.files(".", full.names=TRUE)
snpden_all <- lapply(files_snpden, function(f) {
  df <- read.table(f, header=TRUE, sep="\t")
  df$WINDOW_SIZE <- gsub("snp_density_output_|\\.snpden$", "", basename(f))
  df
}) %>% bind_rows()

# snpden_all: row-bound .snpden files from vcftools --SNPdensity at each window size,
# columns: CHROM, BIN_START, SNP_COUNT, VARIANTS.KB, window_size

#one row per window size: how many windows, and what % are empty vs carry at least one SNP
snpden_summary <- snpden_all %>%
  group_by(WINDOW_SIZE) %>%
  summarise(
    total_windows      = n(),
    pct_zero           = mean(SNP_COUNT == 0) * 100,
    #pct_1_499          = mean(SNP_COUNT >= 1 & SNP_COUNT < 500) * 100,
    pct_at_least_1   = mean(SNP_COUNT >= 1) * 100
  )


#changes ###bp from a character string to numeric
#sorting numerically first, then locking that order in as factor levels so the x axis
#reads 5000, 10000, 15000... rather than alphabetically (10000 before 5000)
snpden_summary <- snpden_summary %>%
  mutate(window_bp = as.numeric(gsub("bp", "", WINDOW_SIZE))) %>%
  arrange(window_bp) %>%
  mutate(WINDOW_SIZE = factor(WINDOW_SIZE, levels = unique(WINDOW_SIZE)))

snpden_summary

# --- colors: edit these, names must match the factor labels below ---
snp_cols <- c(
  "0 SNPs"  = "#0A2F57",
  "≥1 SNPs" = "#2E86C1"
)

#wide -> long so the two percentage columns become a single fill category
#factor labels are taken from names(snp_cols) so colours and labels stay in sync
snpden_long <- snpden_summary %>%
  select(WINDOW_SIZE, pct_zero, pct_at_least_1) %>%
  tidyr::pivot_longer(cols = starts_with("pct"),
                      names_to = "category", values_to = "pct") %>%
  mutate(category = factor(category,
                           levels = c("pct_zero", "pct_at_least_1"),
                           labels = names(snp_cols)))

#stacked bar: each window size sums to 100%
p_snpden <- ggplot(snpden_long, aes(x = factor(WINDOW_SIZE), y = pct, fill = category)) +
  geom_col(position = "stack") +
  scale_fill_manual(values = snp_cols) +
  labs(x = "Window size (bp)", y = "% of windows", fill = "SNP density",
       title = "Proportion of windows meeting SNP density threshold") +
  theme_bw(base_size = 14)

p_snpden

#--- save outputs ---
#output_dir is an absolute path; setwd() above moved us to snpden_dir, so relative paths would land in the wrong place
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

#plot, both formats: png for quick viewing, pdf as vector for the thesis
ggsave(file.path(output_dir, "snp_density_by_window_size.png"),
       plot = p_snpden, width = 10, height = 6, dpi = 300)
ggsave(file.path(output_dir, "snp_density_by_window_size.pdf"),
       plot = p_snpden, width = 10, height = 6)

#summary table alongside the plot, so the percentages behind the bars are recoverable
write.table(snpden_summary,
            file = file.path(output_dir, "snp_density_summary.tsv"),
            sep = "\t", quote = FALSE, row.names = FALSE)