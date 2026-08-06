#!/usr/bin/env Rscript
# =============================================================================
# Script 3: 03_visualize_discordance.R
#
# PURPOSE
#   Produces two figures from master_long.tsv:
#
#   Figure 1a — Discordance heatmap
#     Rows    = isolates, ordered by phylogenetic tree
#     Columns = genes, ordered by hierarchical clustering
#     Fill    = discordance class (g+t+, g+t-, g-t+, g-t-)
#     Faceted by evaluation type (antibiotic vs methylation runs)
#     Annotated with isolate metadata (farm, season, ST) as side strips
#
#   Figure 1b — Discordance class bar charts
#     1b-i:  stacked bar, one bar per trait, showing class proportions
#     1b-ii: faceted bar, one panel per evaluation type
#
# USAGE
#   Rscript 03_visualize_discordance.R \
#       --master   /path/to/master_long.tsv \
#       --tree     /path/to/tree.nwk \
#       --outdir   /path/to/figures \
#       [--width   12] \   # figure width in inches (default 12)
#       [--height  10]     # figure height in inches (default 10)
#
# REQUIRED R PACKAGES
#   ggplot2, dplyr, tidyr, readr, stringr, forcats,
#   ape (read tree), ggtree (tree + heatmap layout)
#
# INSTALL if needed:
#   install.packages(c("ggplot2","dplyr","tidyr","readr","stringr","forcats","ape"))
#   if (!require("BiocManager")) install.packages("BiocManager")
#   BiocManager::install("ggtree")
# =============================================================================

suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(tidyr)
  library(readr)
  library(stringr)
  library(forcats)
  library(ape)
})

# ggtree is optional — if not available we fall back to alphabetical isolate order
# and warn the user
USE_GGTREE <- requireNamespace("ggtree", quietly = TRUE)
if (USE_GGTREE) {
  suppressPackageStartupMessages(library(ggtree))
  suppressPackageStartupMessages(library(ggplotify))  # as.ggplot() for ggtree objects
  cat("ggtree available — will use phylogenetic isolate ordering\n")
} else {
  cat("NOTE: ggtree not found. Install via BiocManager::install('ggtree')\n")
  cat("      Falling back to alphabetical isolate ordering for now.\n\n")
}

# ============================================================================ #
# SECTION 1: Argument parsing
# ============================================================================ #
args <- commandArgs(trailingOnly = TRUE)
parse_arg <- function(flag, default = NULL) {
  idx <- which(args == flag)
  if (length(idx) > 0 && idx < length(args)) return(args[idx + 1])
  default
}

MASTER_FILE <- parse_arg("--master", "collated_output/master_long.tsv")
TREE_FILE   <- parse_arg("--tree",   NULL)
OUTDIR      <- parse_arg("--outdir", "figures")
FIG_WIDTH   <- as.numeric(parse_arg("--width",  "14"))
FIG_HEIGHT  <- as.numeric(parse_arg("--height", "10"))

dir.create(OUTDIR, recursive = TRUE, showWarnings = FALSE)

cat("=== 03_visualize_discordance.R ===\n")
cat("master :", MASTER_FILE, "\n")
cat("tree   :", if (is.null(TREE_FILE)) "none (use --tree)" else TREE_FILE, "\n")
cat("outdir :", OUTDIR, "\n\n")

# ============================================================================ #
# SECTION 2: Load and prepare data
# ============================================================================ #
cat("Loading master table...\n")
master <- read_tsv(MASTER_FILE, show_col_types = FALSE) |>
  mutate(
    isolate          = as.character(isolate),
    discordance_class = factor(discordance_class,
                               levels = c("g+t+", "g-t+", "g+t-", "g-t-"))
  )

cat("  Rows:", nrow(master), "\n")
cat("  Isolates:", n_distinct(master$isolate), "\n")
cat("  Genes:", n_distinct(master$gene), "\n")
cat("  Evaluations:", n_distinct(master$evaluation), "\n\n")

# ============================================================================ #
# SECTION 3: Colour palette
#
# Colourblind-safe palette for the four discordance classes.
# Warm colours = discordant; cool/neutral = concordant.
# This makes discordance cells stand out immediately.
#
#   g+t+  concordant resistant  -> steel blue  (gene + resistance, expected)
#   g-t+  mystery resistance    -> red/orange  (resistance, no gene — notable)
#   g+t-  silent ARG            -> yellow/gold (gene present, silent — notable)
#   g-t-  concordant susceptible-> light grey  (nothing, expected)
#   NA    not tested             -> white
# ============================================================================ #
DISC_COLOURS <- c(
  "g+t+" = "#2166AC",   # steel blue   — concordant resistant
  "g-t+" = "#D6604D",   # warm red     — mystery resistance (NO gene, HAS phenotype)
  "g+t-" = "#F4A582",   # soft orange  — silent ARG (HAS gene, NO phenotype)
  "g-t-" = "#D9D9D9"    # light grey   — concordant susceptible
)

DISC_LABELS <- c(
  "g+t+" = "Concordant R  (gene present, phenotype R)",
  "g-t+" = "Mystery resistance  (no gene, phenotype R)",
  "g+t-" = "Silent ARG  (gene present, phenotype S)",
  "g-t-" = "Concordant S  (no gene, phenotype S)"
)

# Separate palette and labels for methylation figures.
# In methylation runs, t+ = methylated, t- = unmethylated.
# There is no discordance concept — these are co-occurrence classes.
METH_COLOURS <- c(
  "g+t+" = "#1B7837",   # dark green  — gene present, isolate methylated
  "g+t-" = "#A6DBA0",   # light green — gene present, isolate unmethylated
  "g-t+" = "#762A83",   # dark purple — gene absent,  isolate methylated
  "g-t-" = "#E7D4E8"    # light purple— gene absent,  isolate unmethylated
)

METH_LABELS <- c(
  "g+t+" = "Gene present, methylated",
  "g+t-" = "Gene present, unmethylated",
  "g-t+" = "Gene absent, methylated",
  "g-t-" = "Gene absent, unmethylated"
)

# ============================================================================ #
# SECTION 4: Determine isolate order
#
# Priority:
#   1. Phylogenetic order from .nwk tree (if --tree supplied and ggtree available)
#   2. Alphabetical fallback
#
# The tree tip labels must match the isolate IDs in master_long.tsv exactly.
# We check this and warn on any mismatch.
# ============================================================================ #
cat("Determining isolate order...\n")

get_tree_order <- function(tree_file) {
  tree <- read.tree(tree_file)
  # ggtree lays out tips top-to-bottom; we want them bottom-to-top for the
  # heatmap (so tip 1 is at y=1 = bottom), so we reverse the order.
  tip_order <- rev(tree$tip.label)
  cat("  Tree tips:", length(tip_order), "\n")
  tip_order
}

if (!is.null(TREE_FILE) && file.exists(TREE_FILE)) {
  tree_order <- get_tree_order(TREE_FILE)

  # Check overlap between tree tips and master isolate IDs
  master_ids <- unique(master$isolate)
  in_both    <- intersect(tree_order, master_ids)
  only_tree  <- setdiff(tree_order, master_ids)
  only_master <- setdiff(master_ids, tree_order)

  if (length(only_tree) > 0)
    cat("  WARN: tips in tree but not in master:", paste(only_tree, collapse=", "), "\n")
  if (length(only_master) > 0)
    cat("  WARN: isolates in master but not in tree:", paste(only_master, collapse=", "), "\n")

  cat("  Isolates matched between tree and master:", length(in_both), "\n")
  ISOLATE_ORDER <- tree_order[tree_order %in% master_ids]
} else {
  cat("  No tree file — using alphabetical order\n")
  ISOLATE_ORDER <- sort(unique(master$isolate))
}

# ============================================================================ #
# SECTION 5: Determine gene (column) order
#
# Within each evaluation group, cluster genes by similarity of their
# presence/absence pattern across isolates using hierarchical clustering
# (binary distance, complete linkage).
#
# Genes from different evaluations are grouped by evaluation first,
# then ordered by clustering within each group.
# ============================================================================ #
cat("Clustering genes for column order...\n")

cluster_genes <- function(df, isolate_order) {
  # Build a wide matrix: rows = isolates, columns = genes, values = ARG_present
  wide <- df |>
    select(isolate, gene, ARG_present) |>
    distinct() |>
    pivot_wider(names_from = gene, values_from = ARG_present, values_fill = 0)

  # Reorder rows to match isolate_order
  wide <- wide |>
    mutate(isolate = factor(isolate, levels = isolate_order)) |>
    arrange(isolate)

  mat <- as.matrix(wide[, -1])   # drop isolate column
  rownames(mat) <- wide$isolate

  if (ncol(mat) <= 1) return(colnames(mat))   # can't cluster one column

  # Transpose: cluster genes (columns become rows for dist())
  gene_dist <- dist(t(mat), method = "binary")
  gene_clust <- hclust(gene_dist, method = "complete")
  gene_clust$labels[gene_clust$order]
}

# Cluster genes separately within each evaluation, then concatenate.
# group_map drops the grouping column from .x, so we pass the group key
# via .y (a one-row tibble of the grouping variable values).
gene_order <- master |>
  group_by(evaluation) |>
  group_map(~ {
    ord <- cluster_genes(.x, ISOLATE_ORDER)
    tibble(gene = ord, evaluation = .y$evaluation)   # .y holds the group key
  }) |>
  bind_rows() |>
  mutate(gene_rank = row_number())   # global rank across all evaluations

# Join gene_rank back onto master so we can order columns in the heatmap
master <- master |>
  left_join(gene_order, by = c("gene", "evaluation"))

cat("  Gene order determined\n\n")

# ============================================================================ #
# SECTION 6: Build metadata annotation strip
#
# One row per isolate, showing farm, season, ST, plasmid as colored strips
# to the left of the heatmap. We'll use geom_tile on a separate coordinate
# system and combine with patchwork.
# ============================================================================ #

isolate_meta <- master |>
  distinct(isolate, farm, season, ST, plasmid) |>
  mutate(isolate = factor(isolate, levels = ISOLATE_ORDER))

# ============================================================================ #
# SECTION 7: Figure 1a — Discordance heatmap
#
# Layout:
#   Main panel:  isolate (y) × gene (x), fill = discordance_class
#   Facet columns: evaluation (antibiotic runs | methylation runs)
#   Facet rows:   none (all isolates together, ordered by tree)
#   Left strips:  farm, season, ST as colored annotation columns
# ============================================================================ #
cat("Building Figure 1a: Discordance heatmap...\n")

# Create display labels for genes: shorten long names
# mdfA -> mdfA, Escherichia_coli_mdfA -> mdfA, etc.
master <- master |>
  mutate(
    gene_label = gene |>
      str_remove("^Escherichia_coli_") |>
      str_remove("^[A-Z][a-z]+_[a-z]+_") |>   # remove genus_species_ prefix
      str_replace_all("_", " ")
  )

# Set factor levels for isolate and gene ordering
master <- master |>
  mutate(
    isolate    = factor(isolate, levels = ISOLATE_ORDER),
    gene_label = factor(gene_label,
                        levels = unique(gene_label[order(gene_rank)]))
  )

# Evaluation display labels (shorter names for facet strips)
eval_labels <- c(
  "individual_antibiotic_resistance"        = "Individual antibiotic",
  "more_than_1_drug_resistance"             = ">1 drug resistance",
  "multidrug_resistance"                    = "Multidrug resistance",
  "antibiotic_class_resistance"             = "Antibiotic class",
  "methylated_vs_unmethylated_trait"        = "Methylation (all farms)",
  "methylated_vs_unmethylated_trait_no_farmB" = "Methylation (no farm B)",
  "methylated_vs_unmethylated_trait_w_farmB"  = "Methylation (with farm B)",
  "motif_methylation_trait_no_farmB"        = "Motif methylation (no farm B)"
)

master <- master |>
  mutate(
    eval_label = recode(evaluation, !!!eval_labels),
    # If not in the lookup, use the raw value with underscores replaced
    eval_label = if_else(is.na(eval_label) | eval_label == evaluation,
                         str_replace_all(evaluation, "_", " "),
                         eval_label)
  )

# Split into AMR evaluations and methylation evaluations for separate panels
amr_evals   <- master |> filter(!str_detect(evaluation, "methyl")) |>
  pull(evaluation) |> unique()
meth_evals  <- master |> filter(str_detect(evaluation, "methyl")) |>
  pull(evaluation) |> unique()

make_heatmap <- function(data, title_suffix = "",
                         fill_colours = DISC_COLOURS,
                         fill_labels  = DISC_LABELS,
                         legend_title = "Discordance class") {

  # x-axis: one column per gene, within each evaluation facet
  data <- data |>
    arrange(gene_rank) |>
    mutate(gene_label = factor(gene_label, levels = unique(gene_label)))

  p <- ggplot(data,
              aes(x     = gene_label,
                  y     = isolate,
                  fill  = discordance_class)) +

    geom_tile(colour = "white", linewidth = 0.4) +

    scale_fill_manual(
      values   = fill_colours,
      labels   = fill_labels,
      na.value = "white",
      name     = legend_title,
      drop     = FALSE
    ) +

    facet_grid(
      cols = vars(eval_label),
      scales = "free_x",   # different genes per evaluation
      space  = "free_x"    # column width proportional to gene count
    ) +

    labs(
      title    = paste("Phenotype-genotype discordance heatmap", title_suffix),
      subtitle = "Isolates ordered by phylogenetic tree | Genes clustered by presence/absence similarity",
      x        = "Gene",
      y        = "Isolate"
    ) +

    theme_minimal(base_size = 11) +
    theme(
      # x-axis gene labels: angled for readability
      axis.text.x       = element_text(angle = 45, hjust = 1, size = 8),
      axis.text.y       = element_text(size  = 9, face = "bold"),
      # facet strip styling
      strip.text        = element_text(size = 8, face = "bold",
                                       margin = margin(3, 3, 3, 3)),
      strip.background  = element_rect(fill = "#F0F0F0", colour = NA),
      # legend
      legend.position   = "bottom",
      legend.title      = element_text(face = "bold"),
      legend.key.size   = unit(0.5, "cm"),
      # panel
      panel.grid        = element_blank(),
      panel.border      = element_rect(colour = "#CCCCCC", fill = NA, linewidth = 0.5),
      plot.title        = element_text(face = "bold", size = 13),
      plot.subtitle     = element_text(size = 9, colour = "grey40"),
      plot.margin       = margin(10, 10, 10, 10)
    )

  p
}

# Build separate heatmaps for AMR and methylation evaluations
# (combining them in one panel makes genes too small to read)
p1a_amr <- make_heatmap(
  master |> filter(evaluation %in% amr_evals),
  title_suffix  = "— AMR evaluations",
  fill_colours  = DISC_COLOURS,
  fill_labels   = DISC_LABELS,
  legend_title  = "Discordance class"
)

# Methylation heatmap uses different palette and labels.
# t+ = methylated, t- = unmethylated; no discordance concept applies.
p1a_meth <- make_heatmap(
  master |> filter(evaluation %in% meth_evals),
  title_suffix  = "— Methylation evaluations",
  fill_colours  = METH_COLOURS,
  fill_labels   = METH_LABELS,
  legend_title  = "Gene presence x methylation status"
)

# Add metadata annotation strip to the AMR heatmap using a side plot
# Farm and season as color-coded left strip
# We do this by adding a secondary y-axis annotation via geom_tile on a
# separate narrow plot, then combining with patchwork

make_meta_strip <- function(isolate_meta, meta_col, colour_map = NULL,
                             title = "") {
  df <- isolate_meta |>
    mutate(isolate = factor(isolate, levels = ISOLATE_ORDER),
           value   = .data[[meta_col]])

  p <- ggplot(df, aes(x = 1, y = isolate, fill = value)) +
    geom_tile(colour = "white", linewidth = 0.4) +
    labs(x = title, y = NULL, fill = title) +
    theme_minimal(base_size = 10) +
    theme(
      axis.text.x  = element_blank(),   # hide the dummy "1" x-axis label
      axis.text.y  = element_blank(),
      axis.ticks   = element_blank(),
      axis.title.x = element_text(size = 8, face = "bold"),  # keep "Farm"/"Season" as title
      panel.grid   = element_blank(),
      legend.position = "bottom",
      legend.title = element_text(size = 7, face = "bold"),
      legend.text  = element_text(size = 6),
      legend.key.size = unit(0.3, "cm"),
      plot.margin  = margin(0, 2, 0, 2)
    )

  if (!is.null(colour_map)) {
    p <- p + scale_fill_manual(values = colour_map, na.value = "white")
  } else {
    p <- p + scale_fill_brewer(palette = "Set2", na.value = "white")
  }
  p
}

# Combine heatmap + metadata strips using patchwork if available
USE_PATCHWORK <- requireNamespace("patchwork", quietly = TRUE)

if (USE_PATCHWORK) {
  library(patchwork)

  strip_farm   <- make_meta_strip(isolate_meta, "farm",
                                  colour_map = c("5C" = "#E66101", "10A" = "#5E3C99"),
                                  title = "Farm")
  strip_season <- make_meta_strip(isolate_meta, "season",
                                  colour_map = c("Fruhling" = "#74C476", "Herbst" = "#E6550D"),
                                  title = "Season")

  p1a_combined <- strip_farm + strip_season + p1a_amr +
    plot_layout(widths = c(0.04, 0.04, 1), guides = "collect") &
    theme(legend.position = "bottom")

  ggsave(file.path(OUTDIR, "1a_discordance_heatmap_AMR.pdf"),
         p1a_combined,
         width  = FIG_WIDTH + 2,
         height = FIG_HEIGHT,
         device = "pdf")

  ggsave(file.path(OUTDIR, "1a_discordance_heatmap_methylation.pdf"),
         p1a_meth,
         width  = FIG_WIDTH,
         height = FIG_HEIGHT,
         device = "pdf")

  cat("  Saved: 1a_discordance_heatmap_AMR.pdf\n")
  cat("  Saved: 1a_discordance_heatmap_methylation.pdf\n")

} else {
  cat("NOTE: install 'patchwork' for metadata annotation strips\n")
  cat("      install.packages('patchwork')\n")

  ggsave(file.path(OUTDIR, "1a_discordance_heatmap_AMR.pdf"),
         p1a_amr,
         width = FIG_WIDTH, height = FIG_HEIGHT, device = "pdf")
  ggsave(file.path(OUTDIR, "1a_discordance_heatmap_methylation.pdf"),
         p1a_meth,
         width = FIG_WIDTH, height = FIG_HEIGHT, device = "pdf")
  cat("  Saved heatmaps without metadata strips\n")
}

# ---- TSV for heatmap figures ----
# One row per (isolate x gene) — exactly one row per heatmap cell.
# Columns:
#   phylo_order        : isolate position in tree (1 = top of heatmap)
#   isolate            : isolate ID
#   farm, season, ST, plasmid : metadata shown in side annotation strips
#   original_folder    : scoary2 run folder
#   evaluation         : analysis type (what was tested)
#   eval_label         : display name used in facet strip
#   trait              : specific trait (e.g. AMP, TET)
#   gene               : gene name
#   gene_label         : display name used on x-axis
#   gene_rank          : column position in heatmap (left to right)
#   discordance_class  : the cell fill colour
#                          g+t+ = Concordant R  (blue)
#                          g-t+ = Mystery R     (dark red)
#                          g+t- = Silent ARG    (salmon)
#                          g-t- = Concordant S  (grey)
#   ARG_present        : 1/0 from coverage matrix (g+ = 1, g- = 0)
#   phenotype_resistant: TRUE/FALSE (t+ = TRUE, t- = FALSE)
#   phenotype          : raw phenotype string from metadata
#   genotype           : ARG / no ARG from metadata
#   fisher_q           : scoary2 corrected p-value for this gene-trait association
#   empirical_p        : scoary2 empirical p-value
#   odds_ratio         : scoary2 odds ratio
#   g_plus_t_plus etc  : scoary2 contingency counts (gene-level, same per all
#                        isolates for this gene x trait)

# Add explicit phylo_order column (position in ISOLATE_ORDER, 1 = top of heatmap)
phylo_df <- tibble(
  isolate    = ISOLATE_ORDER,
  phylo_order = seq_along(ISOLATE_ORDER)
)

make_heatmap_tsv <- function(data) {
  data |>
    left_join(phylo_df, by = "isolate") |>
    select(
      phylo_order,
      isolate, farm, season, ST, plasmid,
      original_folder, evaluation, eval_label,
      trait, gene, gene_label, gene_rank,
      discordance_class, ARG_present, phenotype_resistant,
      phenotype, genotype,
      fisher_q, empirical_p, odds_ratio,
      g_plus_t_plus, g_plus_t_minus, g_minus_t_plus, g_minus_t_minus
    ) |>
    arrange(phylo_order, gene_rank)
}

heatmap_amr_tsv  <- master |> filter(evaluation %in% amr_evals)  |> make_heatmap_tsv()
heatmap_meth_tsv <- master |> filter(evaluation %in% meth_evals) |> make_heatmap_tsv()

write_tsv(heatmap_amr_tsv,
          file.path(OUTDIR, "1a_discordance_heatmap_AMR.tsv"))
write_tsv(heatmap_meth_tsv,
          file.path(OUTDIR, "1a_discordance_heatmap_methylation.tsv"))
cat("  Saved: 1a_discordance_heatmap_AMR.tsv\n")
cat("  Saved: 1a_discordance_heatmap_methylation.tsv\n")

# ============================================================================ #
# SECTION 8: Figure 1b — Discordance class bar charts
#
# 1b-i:  One stacked bar per trait — absolute counts, stacked by class
#         Shows which traits have the most discordance overall
#
# 1b-ii: Faceted by evaluation — proportional bars
#         Shows discordance profile within each evaluation type
#
# For methylation traits, phenotype_resistant is always FALSE (no phenotype
# match possible), so g+t+ and g-t+ will be 0. These are shown but labelled.
# ============================================================================ #
cat("Building Figure 1b: Bar charts...\n")

# Summarise counts per (evaluation, trait, gene, discordance_class)
# Then roll up to (evaluation, trait, discordance_class) for the bar chart
# Each isolate x gene combination is one observation
bar_data <- master |>
  count(evaluation, eval_label, trait, discordance_class) |>
  # Compute proportion within each (evaluation, trait) group
  group_by(evaluation, trait) |>
  mutate(prop = n / sum(n)) |>
  ungroup() |>
  # Order traits: AMR traits first, then methylation
  mutate(
    is_methylation = str_detect(evaluation, "methyl"),
    trait_label    = str_replace_all(trait, "_", " ")
  )

# ---- 1b-i: Stacked absolute count bar, one bar per trait ----
# Separate AMR and methylation traits to keep the plot readable
make_bar_count <- function(data, title_suffix = "",
                           fill_colours = DISC_COLOURS,
                           fill_labels  = DISC_LABELS,
                           legend_title = "Discordance class") {
  ggplot(data,
         aes(x    = fct_reorder(trait_label, is_methylation),
             y    = n,
             fill = discordance_class)) +

    geom_col(width = 0.75, colour = "white", linewidth = 0.3) +

    geom_text(aes(label = ifelse(n > 0, n, "")),
              position  = position_stack(vjust = 0.5),
              size      = 3,
              colour    = "white",
              fontface  = "bold") +

    scale_fill_manual(
      values = fill_colours,
      labels = fill_labels,
      name   = legend_title,
      drop   = FALSE
    ) +

    scale_y_continuous(expand = expansion(mult = c(0, 0.05))) +

    labs(
      title    = paste("Discordance class counts per trait", title_suffix),
      subtitle = "Each unit = one (isolate × gene) observation",
      x        = "Trait",
      y        = "Count"
    ) +

    theme_minimal(base_size = 11) +
    theme(
      axis.text.x        = element_text(angle = 45, hjust = 1, size = 9),
      axis.text.y        = element_text(size = 9),
      legend.position    = "bottom",
      legend.title       = element_text(face = "bold", size = 9),
      legend.text        = element_text(size = 8),
      legend.key.size    = unit(0.4, "cm"),
      # direction = horizontal keeps all legend items on one row if they fit,
      # byrow = TRUE wraps to a second row cleanly if they don't
      legend.direction   = "horizontal",
      legend.box         = "horizontal",
      panel.grid.major.x = element_blank(),
      plot.title         = element_text(face = "bold"),
      plot.subtitle      = element_text(colour = "grey40", size = 9),
      # extra bottom margin so the legend never gets clipped by ggsave
      plot.margin        = margin(10, 10, 25, 10)
    ) +
    guides(fill = guide_legend(nrow = 2, byrow = TRUE))
}

p1b_i_amr <- make_bar_count(
  bar_data |> filter(!is_methylation),
  title_suffix = "— AMR traits",
  fill_colours = DISC_COLOURS,
  fill_labels  = DISC_LABELS,
  legend_title = "Discordance class"
)
p1b_i_meth <- make_bar_count(
  bar_data |> filter(is_methylation),
  title_suffix = "— Methylation traits",
  fill_colours = METH_COLOURS,
  fill_labels  = METH_LABELS,
  legend_title = "Gene presence x methylation status"
)

# ---- 1b-ii: Proportional bar, faceted by evaluation ----
make_bar_prop <- function(data, title_suffix = "",
                          fill_colours = DISC_COLOURS,
                          fill_labels  = DISC_LABELS,
                          legend_title = "Discordance class") {
  ggplot(data,
         aes(x    = trait_label,
             y    = prop,
             fill = discordance_class)) +

    geom_col(width = 0.75, colour = "white", linewidth = 0.3) +

    geom_text(aes(label = ifelse(prop > 0.04,
                                 paste0(round(prop * 100), "%"),
                                 "")),
              position  = position_stack(vjust = 0.5),
              size      = 2.8,
              colour    = "white",
              fontface  = "bold") +

    scale_fill_manual(
      values = fill_colours,
      labels = fill_labels,
      name   = legend_title,
      drop   = FALSE
    ) +

    scale_y_continuous(
      labels = scales::percent,
      expand = expansion(mult = c(0, 0.05))
    ) +

    facet_wrap(~ eval_label, scales = "free_x", nrow = 1) +

    labs(
      title    = paste("Discordance class proportions by trait and evaluation",
                       title_suffix),
      subtitle = "Proportions within each (evaluation × trait) group",
      x        = "Trait",
      y        = "Proportion of (isolate × gene) observations"
    ) +

    theme_minimal(base_size = 10) +
    theme(
      axis.text.x      = element_text(angle = 45, hjust = 1, size = 8),
      strip.text        = element_text(face = "bold", size = 8),
      strip.background  = element_rect(fill = "#F0F0F0", colour = NA),
      legend.position   = "bottom",
      legend.title      = element_text(face = "bold"),
      panel.grid.major.x = element_blank(),
      plot.title        = element_text(face = "bold"),
      plot.subtitle     = element_text(colour = "grey40", size = 9)
    )
}

p1b_ii_amr <- make_bar_prop(
  bar_data |> filter(!is_methylation),
  title_suffix = "— AMR",
  fill_colours = DISC_COLOURS,
  fill_labels  = DISC_LABELS,
  legend_title = "Discordance class"
)
p1b_ii_meth <- make_bar_prop(
  bar_data |> filter(is_methylation),
  title_suffix = "— Methylation",
  fill_colours = METH_COLOURS,
  fill_labels  = METH_LABELS,
  legend_title = "Gene presence x methylation status"
)

# Save bar charts
ggsave(file.path(OUTDIR, "1b_i_bar_count_AMR.pdf"),
       p1b_i_amr, width = 8, height = 8, device = "pdf")
ggsave(file.path(OUTDIR, "1b_i_bar_count_methylation.pdf"),
       p1b_i_meth, width = 10, height = 8, device = "pdf")
ggsave(file.path(OUTDIR, "1b_ii_bar_prop_AMR.pdf"),
       p1b_ii_amr, width = FIG_WIDTH, height = 7, device = "pdf")
ggsave(file.path(OUTDIR, "1b_ii_bar_prop_methylation.pdf"),
       p1b_ii_meth, width = FIG_WIDTH, height = 7, device = "pdf")

cat("  Saved: 1b_i_bar_count_AMR.pdf\n")
cat("  Saved: 1b_i_bar_count_methylation.pdf\n")
cat("  Saved: 1b_ii_bar_prop_AMR.pdf\n")
cat("  Saved: 1b_ii_bar_prop_methylation.pdf\n")

# ---- TSV for bar chart figures ----
# Two levels of detail written for each bar chart:
#
# (A) Summary TSV: one row per (evaluation x trait x discordance_class)
#     This is what the bar heights represent.
#     Columns: evaluation, eval_label, trait, trait_label,
#              discordance_class, n (count), prop (proportion), prop_pct
#
# (B) Per-isolate TSV: one row per (isolate x evaluation x trait x gene)
#     Preserves which specific isolates contribute to each bar segment.
#     Includes full isolate metadata so you can trace any bar segment back
#     to individual isolates, farms, seasons, STs.

# --- (A) Summary ---
bar_amr_summary <- bar_data |>
  filter(!is_methylation) |>
  select(evaluation, eval_label, trait, trait_label,
         discordance_class, n, prop) |>
  mutate(prop_pct = round(prop * 100, 1)) |>
  arrange(evaluation, trait, discordance_class)

bar_meth_summary <- bar_data |>
  filter(is_methylation) |>
  select(evaluation, eval_label, trait, trait_label,
         discordance_class, n, prop) |>
  mutate(prop_pct = round(prop * 100, 1)) |>
  arrange(evaluation, trait, discordance_class)

# --- (B) Per-isolate detail ---
# bar_data is summarised; go back to master for per-isolate rows.
# Each row = one (isolate x gene) observation that contributed to a bar segment.
make_bar_isolate_tsv <- function(data) {
  data |>
    left_join(phylo_df, by = "isolate") |>
    select(
      # bar chart axes
      evaluation, eval_label, trait, trait_label,
      discordance_class,
      # isolate identity (who is in this bar segment)
      phylo_order, isolate,
      farm, season, ST, plasmid,
      phenotype, genotype,
      # gene detail (which gene drove this classification)
      gene, gene_label,
      ARG_present, phenotype_resistant,
      # scoary2 stats for this gene-trait pair
      fisher_q, empirical_p, odds_ratio,
      g_plus_t_plus, g_plus_t_minus, g_minus_t_plus, g_minus_t_minus
    ) |>
    arrange(evaluation, trait, discordance_class, phylo_order, gene)
}

bar_amr_isolates  <- master |>
  filter(evaluation %in% amr_evals) |>
  mutate(trait_label = str_replace_all(trait, "_", " "),
         is_methylation = FALSE) |>
  left_join(bar_data |> select(evaluation, trait, eval_label) |> distinct(),
            by = c("evaluation", "trait")) |>
  make_bar_isolate_tsv()

bar_meth_isolates <- master |>
  filter(evaluation %in% meth_evals) |>
  mutate(trait_label = str_replace_all(trait, "_", " "),
         is_methylation = TRUE) |>
  left_join(bar_data |> select(evaluation, trait, eval_label) |> distinct(),
            by = c("evaluation", "trait")) |>
  make_bar_isolate_tsv()

# Write both levels
write_tsv(bar_amr_summary,
          file.path(OUTDIR, "1b_bar_AMR_summary.tsv"))
write_tsv(bar_meth_summary,
          file.path(OUTDIR, "1b_bar_methylation_summary.tsv"))
write_tsv(bar_amr_isolates,
          file.path(OUTDIR, "1b_bar_AMR_per_isolate.tsv"))
write_tsv(bar_meth_isolates,
          file.path(OUTDIR, "1b_bar_methylation_per_isolate.tsv"))
cat("  Saved: 1b_bar_AMR_summary.tsv\n")
cat("  Saved: 1b_bar_methylation_summary.tsv\n")
cat("  Saved: 1b_bar_AMR_per_isolate.tsv\n")
cat("  Saved: 1b_bar_methylation_per_isolate.tsv\n")

# ============================================================================ #
# SECTION 9: Summary table — discordant isolates
#
# A quick TSV of just the discordant rows (g+t- and g-t+) with key columns,
# useful for manual inspection and as a supplement table.
# ============================================================================ #
cat("\nWriting discordance summary tables...\n")

discord_summary <- master |>
  filter(discordance_class %in% c("g+t-", "g-t+")) |>
  select(isolate, farm, season, ST, phenotype, genotype,
         evaluation, trait, gene, gene_label,
         discordance_class, ARG_present, phenotype_resistant,
         fisher_q, odds_ratio) |>
  arrange(discordance_class, evaluation, trait, gene, isolate)

write_tsv(discord_summary,
          file.path(OUTDIR, "discordant_isolates_summary.tsv"))
cat("  Saved: discordant_isolates_summary.tsv\n")
cat("  Discordant rows:", nrow(discord_summary), "\n")
cat("    g+t- (silent ARG)       :", sum(discord_summary$discordance_class == "g+t-"), "\n")
cat("    g-t+ (mystery resistance):", sum(discord_summary$discordance_class == "g-t+"), "\n")

cat("\n=== Done ===\n")
cat("Finished:", format(Sys.time()), "\n")
cat("Outputs in:", OUTDIR, "\n")