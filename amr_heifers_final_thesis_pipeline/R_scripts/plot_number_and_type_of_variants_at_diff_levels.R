setwd("/Users/amoriki/Desktop/Code/MSc/Thesis/Code/fromVSCode/output/from_snpSift_and_gff_hits_join")

variant_file <- read_tsv("variants_in_window.tsv")

#filter for smn_tet_w vs noARG
smn_tet_comp_regions <- variant_file[variant_file$comparison == "SMN_TET_no_ARG_vs_SMN_TET_wARG", ]

#filter for one candidate region
first_region_start_2240001 <- smn_tet_comp_regions[smn_tet_comp_regions$window_start == 2240001, ]

#filter for other candidate region
second_region_start_2420001 <- smn_tet_comp_regions[smn_tet_comp_regions$window_start == 2420001, ]

#plot for variants region
library(tidyverse)

#with duplicates and decomposed
ggplot(smn_tet_comp_regions, aes(x = effect)) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
  labs(x = NULL, y = "Number of variants",
       title = "Variant effects, SMN_TET_noARG vs SMN_TET_wARG") +
  theme_minimal()

ggplot(first_region_start_2240001, aes(x = effect)) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
  labs(x = NULL, y = "Number of variants",
       title = "Variant effects, SMN_TET_noARG vs SMN_TET_wARG Region1") +
  theme_minimal()

ggplot(second_region_start_2420001, aes(x = effect)) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
  labs(x = NULL, y = "Number of variants",
       title = "Variant effects, SMN_TET_noARG vs SMN_TET_wARG Region 2") +
  theme_minimal()


#DISTINCT
smn_tet_distinct <- smn_tet_comp_regions |>
  distinct(position, ref, alt, effect)

ggplot(smn_tet_distinct, aes(x = effect)) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
  labs(x = NULL, y = "Number of variants",
       title = "Variant effects, SMN_TET_noARG vs SMN_TET_wARG Distinct") +
  theme_minimal()

region1_distinct <- first_region_start_2240001 |>
  distinct(position, ref, alt, effect)

ggplot(region1_distinct, aes(x = effect)) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
  labs(x = NULL, y = "Number of variants",
       title = "Variant effects, SMN_TET_noARG vs SMN_TET_wARG Region1 Distinct") +
  theme_minimal()

region2_distinct <- second_region_start_2420001|>
  distinct(position, ref, alt, effect)

ggplot(region2_distinct, aes(x = effect)) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
  labs(x = NULL, y = "Number of variants",
       title = "Variant effects, SMN_TET_noARG vs SMN_TET_wARG Region2 Distinct") +
  theme_minimal()

#plot for variants in gene, or locus tags?
#filter for other candidate region
pheT <- first_region_start_2240001 |>
  filter(gene == "pheT")

#with duplicates and decomposed
ggplot(pheT, aes(x = effect)) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
  labs(x = NULL, y = "Number of variants",
       title = "Variant effects, pheT") +
  theme_minimal()

#pheT Distinct
pheT_distinct <- first_region_start_2240001 |>
  filter(gene == "pheT") |>
  distinct(position, ref, alt, effect)

ggplot(pheT_distinct, aes(x = effect)) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
  labs(x = NULL, y = "Number of variants",
       title = "Variant effects, pheT Distinct") +
  theme_minimal()

#Plotting function
plot_locus <- function(df, tag) {
  d <- df |>
    filter(locus_tag == tag) |>
    distinct(position, ref, alt, effect)
  
  gene_name <- df |> filter(locus_tag == tag) |> pull(gene) |> unique()
  gene_name <- gene_name[!is.na(gene_name)][1]
  
  plot_title <- if (is.na(gene_name) || length(gene_name) == 0) {
    tag
  } else {
    paste0(tag, " (", gene_name, ")")
  }
  
  ggplot(d, aes(x = effect)) +
    geom_bar() +
    geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
    labs(x = NULL, y = "Number of variants", title = plot_title) +
    theme_minimal()
}

tags <- first_region_start_2240001 |>
  filter(!is.na(locus_tag)) |>
  distinct(locus_tag) |>
  pull(locus_tag)

locus_plots <- lapply(tags, \(t) plot_locus(first_region_start_2240001, t))
names(locus_plots) <- tags

locus_plots[["BDFCGIOG_02150"]]              # one at a time
patchwork::wrap_plots(locus_plots, ncol = 3) # all at once

dir.create("locus_plots", showWarnings = FALSE)

for (t in tags) {
  ggsave(file.path("locus_plots", paste0(t, ".png")),
         plot_locus(first_region_start_2240001, t),
         width = 4, height = 3, dpi = 150)
}

plot_variants_locus_plots <- first_region_start_2240001 |>
  filter(!is.na(i.locus_tag)) |>
  distinct(position, ref, alt, effect, i.locus_tag) |>
  group_split(i.locus_tag) |>
  lapply(\(d) {
    tag <- unique(d$i.locus_tag)
    ggplot(d, aes(x = effect)) +
      geom_bar() +
      geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.4) +
      labs(x = NULL, y = "Number of variants", title = tag) +
      theme_minimal()
  })

sapply(plot_variants_locus_plots, \(p) nrow(p$data))

patchwork::wrap_plots(plot_variants_locus_plots, ncol = 3)
sapply(plot_variants_locus_plots, \(p) nrow(p$data))

sapply(tags, \(t) nrow(filter(first_region_start_2240001, locus_tag == t)))
