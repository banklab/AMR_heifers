#!/usr/bin/env Rscript
#loading libraries
library(ggplot2)
library(dplyr)
library(patchwork)

#this script reads in the Fst, pi, and Tajima's D results from vcftools, and generates plots for each comparison of interest. It also calculates genome-wide medians for each statistic, and saves the results to output files.
#args passed in from the sbatch wrapper, positional:
# [1] window size in bp, [2] output dir, [3] pi dir, [4] fst dir, [5] tajD dir
args <- commandArgs(trailingOnly = TRUE)

window_size <- as.numeric(args[1])
output_dir  <- args[2]
pi_dir      <- args[3]
fst_dir     <- args[4]
tajD_dir    <- args[5]

#setting so that axis numbers are not in scientific notation -> kinda hard to see/read
options(scipen=999)

window_label <- paste0(window_size / 1000, "kb")

#the three stats dirs are passed in directly, so no base_dir/folder_* construction needed
folder_fst  <- fst_dir
folder_pi   <- pi_dir
folder_tajD <- tajD_dir

dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

# --- color palette shared across pi and tajD panels ---
group_colors <- c(
  "SMN_TET_wARG"   = "darkorange",
  "SMN_TET_no_ARG" = "steelblue",
  "AMP_CHL_SMN"    = "firebrick",
  "susceptible"    = "darkgreen"
)

# --- for the titles ___
group_labels <- c(
  "SMN_TET_wARG"   = "SMN-TET with ARGs",
  "SMN_TET_no_ARG" = "SMN-TET without ARGs",
  "AMP_CHL_SMN"    = "AMP-CHL-SMN",
  "susceptible"    = "Pan-susceptible"
)

# group name(s) -> display name(s); falls back to the old underscore-swap if a name isn't in the table
pretty_group <- function(x) {
  out <- unname(group_labels[x])
  ifelse(is.na(out), gsub("_", " ", x), out)
}

# "SMN_TET_wARG_vs_susceptible" -> "SMN-TET w ARG vs susceptible" (vectorised)
pretty_comparison <- function(comp) {
  vapply(comp, function(cn) paste(pretty_group(strsplit(cn, "_vs_")[[1]]), collapse = " vs "),
         character(1), USE.NAMES = FALSE)
}

# ----

#processing of stats
##FST (all pops, comparisons)
#matches pattern of vcftools' fst files
files_fst <- list.files(folder_fst, pattern="*.windowed.weir.fst", full.names=TRUE)
#all fst files as one; load as a df
fst_all <- lapply(files_fst, function(f) {
  df <- read.table(f, header=TRUE)
  df$comparison <- gsub(".windowed.weir.fst", "", basename(f))
  df
}) %>% bind_rows()

#removes where fst just wasnt calculated and was na
fst_all <- fst_all[!is.na(fst_all$WEIGHTED_FST), ]
fst_all$mid_window <- (fst_all$BIN_START + fst_all$BIN_END) / 2 #gets midpoint of windows

#clean up comparison just in case -> make sure naming matches
fst_all$comparison <- gsub("_sus$", "_susceptible", fst_all$comparison)
fst_all$comparison <- gsub("_sus_", "_susceptible_", fst_all$comparison)
fst_all$comparison <- gsub("SMN_TETnoARG", "SMN_TET_no_ARG", fst_all$comparison)
fst_all$comparison <- gsub("SMN_TETwARG", "SMN_TET_wARG", fst_all$comparison)
fst_all$comparison <- gsub("^fst_", "", fst_all$comparison)
fst_all$comparison <- gsub("SMNTETwARG", "SMN_TET_wARG", fst_all$comparison)
fst_all$comparison <- gsub("SMNTETnoARG", "SMN_TET_no_ARG", fst_all$comparison)

#check naming of population names in $comparison
unlist(strsplit(unique(fst_all$comparison), "_vs_")) |> unique()

#genome wide mean by comparison
fst_genome_wide_weighted_median <-fst_all %>%
  group_by(comparison) %>%
  summarise(median_FST = median(WEIGHTED_FST),
            n_windows  = n(),
            .groups = "drop")
fst_genome_wide_weighted_median
write.table(fst_genome_wide_weighted_median,
            file.path(output_dir, paste0("fst_genome_wide_weighted_median_by_comparison.tsv")),
            sep="\t", quote=FALSE, row.names=FALSE, col.names=TRUE)


##PI (per population)
#matches pattern of vcftools' pi files
files_pi <- list.files(folder_pi, pattern="*.windowed.pi", full.names=TRUE)

#all pi files as one; load as a df
pi_all <- lapply(files_pi, function(f) {
  df <- read.table(f, header=TRUE)
  df$group <- gsub("pi_stats_|\\.windowed\\.pi", "", basename(f))
  df
}) %>% bind_rows()
#rm na
pi_all <- pi_all[!is.na(pi_all$PI), ]
#get midpoint of window
pi_all$mid_window <- (pi_all$BIN_START + pi_all$BIN_END) / 2


#genome wide mean by comparison
pi_genome_wide_weighted_median <-pi_all %>%
  group_by(group) %>%
  summarise(median_PI = median(PI),
            n_windows  = n(),
            .groups = "drop")
pi_genome_wide_weighted_median
write.table(pi_genome_wide_weighted_median,
            file.path(output_dir, paste0("pi_genome_wide_weighted_median_per_group.tsv")),
            sep="\t", quote=FALSE, row.names=FALSE, col.names=TRUE)

##Tajimas D (per population)
#matches pattern of vcftools' TajD files
files_tajD <- list.files(folder_tajD, pattern="*.Tajima.D", full.names=TRUE)

#all TajD files as one; load as a df
tajD_all <- lapply(files_tajD, function(f) {
  df <- read.table(f, header=TRUE)
  df$group <- gsub("tajimasD_stats_|\\.Tajima\\.D", "", basename(f))
  df
}) %>% bind_rows()
#rm na
tajD_all <- tajD_all[!is.na(tajD_all$TajimaD), ]
#get midpoint of window; tajD bin_start is 0-based (pi and fst is 1-based) -> window_size +1 addresses that so that the mid_window matches for all
tajD_all$mid_window <- tajD_all$BIN_START + ((window_size+1) / 2)

tajD_all <- tajD_all[tajD_all$group != "tajimasD_stats", ]


tajD_genome_wide_weighted_median <-tajD_all %>%
  group_by(group) %>%
  summarise(median_tajD = median(TajimaD),
            n_windows  = n(),
            .groups = "drop")
tajD_genome_wide_weighted_median
write.table(tajD_genome_wide_weighted_median,
            file.path(output_dir, paste0("tajD_genome_wide_weighted_median_per_group.tsv")),
            sep="\t", quote=FALSE, row.names=FALSE, col.names=TRUE)


##PLOTTING
# --- function to build one 3-panel plot per comparison ---
make_comparison_plot <- function(comparison_name, fst_data, pi_data, tajD_data) {
  
  groups <- strsplit(comparison_name, "_vs_")[[1]] #populations being compared
  group1 <- groups[1] #first population being compared
  group2 <- groups[2] #second pop. being compared
  
  #uses the identified group1 and group2 to find the relevant fst, pi and tajD
  fst_sub  <- fst_data[fst_data$comparison == comparison_name, ]
  pi_sub   <- pi_data[pi_data$group %in% c(group1, group2), ]
  tajD_sub <- tajD_data[tajD_data$group %in% c(group1, group2), ]
  
  # FST panel
  p_fst <- ggplot(fst_sub, aes(x=mid_window, y=WEIGHTED_FST)) +
    geom_line(color="black", linewidth=0.5) +
    facet_wrap(~CHROM, scales="free_x", nrow=1) +
    scale_x_continuous(labels=scales::comma) +
    labs(x=NULL, y="Fst",
         title=pretty_comparison(comparison_name)) +
    theme_bw() +
    theme(strip.text=element_blank(),
          strip.background=element_blank(),
          axis.text=element_text(size=12),
          axis.title=element_text(size=14),
          plot.title=element_text(face="bold", size=14))
  
  # pi panel
  p_pi <- ggplot(pi_sub, aes(x=mid_window, y=PI, color=group)) +
    geom_line(linewidth=0.5) +
    scale_color_manual(values=group_colors,
                       labels=pretty_group) +
    facet_wrap(~CHROM, scales="free_x", nrow=1) +
    scale_x_continuous(labels=scales::comma) +
    labs(x=NULL, y="pi", color=NULL) +
    theme_bw() +
    theme(strip.text=element_blank(),
          strip.background=element_blank(),
          axis.text=element_text(size=12),
          axis.title=element_text(size=14),
          legend.position="top",
          legend.text=element_text(size=14))
  
  # Tajima's D panel - per group, same colors as pi
  p_tajD <- ggplot(tajD_sub, aes(x=mid_window, y=TajimaD, color=group)) +
    geom_line(linewidth=0.5) +
    geom_hline(yintercept=0, color="grey50", linetype="dashed", linewidth=0.3) +
    scale_color_manual(values=group_colors,
                       labels=pretty_group) +
    facet_wrap(~CHROM, scales="free_x", nrow=1) +
    scale_x_continuous(labels=scales::comma) +
    labs(x="Position (bp)", y="Tajima's D", color=NULL) +
    theme_bw() +
    theme(strip.text=element_blank(),
          strip.background=element_blank(),
          axis.text=element_text(size=12),
          axis.title=element_text(size=14),
          legend.position="top",
          legend.text=element_text(size=14))
  
  # stack panels
  p_fst / p_pi / p_tajD+
    plot_layout(heights=c(1, 1, 1))
}

# --- generate and save one plot per comparison ---
comparisons <- unique(fst_all$comparison)
writeLines(comparisons, file.path(output_dir, "comparisons.txt"))

library(purrr)   
#plot_list <- comparisons %>%
  #set_names() %>%                       # can comment out; useful when testing code
  #map(make_comparison_plot,
      #fst_data  = fst_all,
      #pi_data   = pi_all,
      #tajD_data = tajD_all)

#walk(plot_list, print)

#save plots for initial plots
pop_gen_stats_plot_dir <- file.path(output_dir, paste0("pop_gen_stats_plot_nonOverlapping_", window_label))
dir.create(pop_gen_stats_plot_dir, showWarnings = FALSE, recursive = TRUE)

for (comp in comparisons) {
  plots <- make_comparison_plot(comp, fst_all, pi_all, tajD_all)
  filename <- file.path(pop_gen_stats_plot_dir, paste0(window_label,"_fst_pi_tajD_", comp, ".pdf"))
  ggsave(filename, plot = plots, width = 14, height = 13)
  message("Saved: ", filename)
}

make_stat_vs_stat_plot <- function(comparison_name, fst_data, pi_data, tajD_data) {
  
  groups <- strsplit(comparison_name, "_vs_")[[1]]
  group1 <- groups[1]
  group2 <- groups[2]
  
  # include BIN_START in selections
  fst_sub  <- fst_data[fst_data$comparison == comparison_name, 
                       c("CHROM","BIN_START","mid_window","WEIGHTED_FST")]
  pi_sub   <- pi_data[pi_data$group %in% c(group1, group2), 
                      c("CHROM","BIN_START","mid_window","PI","group")]
  tajD_sub <- tajD_data[tajD_data$group %in% c(group1, group2), 
                        c("CHROM","BIN_START","mid_window","TajimaD","group")]
  
  # adjust tajD BIN_START to match pi 1-based coordinates
  tajD_sub$BIN_START_adj <- tajD_sub$BIN_START + 1
  
  # merge pi and tajD on adjusted BIN_START
  pi_tajD <- merge(
    pi_sub[, c("CHROM","BIN_START","PI","group")],
    tajD_sub[, c("CHROM","BIN_START_adj","TajimaD","group")],
    by.x=c("CHROM","BIN_START","group"),
    by.y=c("CHROM","BIN_START_adj","group")
  )
  
  # merge pi and fst by position (average pi across groups per window first)
  pi_avg <- pi_sub %>%
    group_by(CHROM, mid_window) %>%
    summarise(median_PI=median(PI, na.rm=TRUE), .groups="drop")
  pi_fst <- merge(pi_avg, fst_sub, by=c("CHROM","mid_window"))
  
  # pi vs Tajima's D
  p_pi_vs_tajD <- ggplot(pi_tajD, aes(x=PI, y=TajimaD, color=group)) +
    geom_point(alpha=0.6, size=1.5) +
    geom_smooth(method="lm", se=FALSE, linewidth=0.5) +
    scale_color_manual(values=group_colors,
                       labels=pretty_group)+
                       #labels=function(x) gsub("_", " ", x)) +
    labs(x="pi", y="Tajima's D", color=NULL,
         title=paste0(pretty_comparison(comparison_name), " - pi vs Tajima's D"))+
         #title=paste0(gsub("_vs_", " vs ", comparison_name), " — pi vs Tajima's D")) +
    theme_bw() +
    theme(legend.position="top") +
    theme(strip.text=element_blank(),
          strip.background=element_blank(),
          axis.text=element_text(size=12),
          axis.title=element_text(size=14),
          legend.position="top",
          legend.text=element_text(size=14))
  
  pi_threshold  <- quantile(pi_fst$median_PI, 0.05, na.rm = TRUE)
  fst_threshold <- quantile(pi_fst$WEIGHTED_FST, 0.95, na.rm = TRUE)
  
  # pi vs FST
  p_pi_vs_fst <- ggplot(pi_fst, aes(x=median_PI, y=WEIGHTED_FST)) +
    geom_point(alpha=0.6, size=1.5, color="steelblue") +
    geom_smooth(method="lm", se=FALSE, color="black", linewidth=0.5) +
    geom_hline(yintercept=fst_threshold, color="red", linetype="dashed", linewidth=0.4) +
    geom_vline(xintercept=pi_threshold, color="green", linetype="dashed", linewidth=0.4) +
    labs(x="pi", y="Fst",
         title=paste0(pretty_comparison(comparison_name), " - pi vs Fst"))+
         #title=paste0(gsub("_vs_", " vs ", comparison_name), " — pi vs FST")) +
    theme_bw()+
    theme(strip.text=element_blank(),
          strip.background=element_blank(),
          axis.text=element_text(size=12),
          axis.title=element_text(size=14),
          legend.position="top",
          legend.text=element_text(size=14))
  
  p_pi_vs_tajD / p_pi_vs_fst
  
  
}

#plot_list <- comparisons %>%
  #set_names() %>%                       # can comment out; useful when testing code
  #map(make_stat_vs_stat_plot,
      #fst_data  = fst_all,
      #pi_data   = pi_all,
      #tajD_data = tajD_all)

#walk(plot_list, print)

#save plots for stats v stats plots
stat_v_stats_plot_dir <- file.path(output_dir, paste0("stat_v_stats_plot_nonOverlapping_", window_label))
dir.create(stat_v_stats_plot_dir, showWarnings = FALSE, recursive = TRUE)

for (comp in comparisons) {
  stat_v_stats_plots <- make_stat_vs_stat_plot(comp, fst_all, pi_all, tajD_all)
  filename <- file.path(stat_v_stats_plot_dir, paste0(window_label,"stats_v_stats_", comp, ".pdf"))
  ggsave(filename, plot=stat_v_stats_plots, width=14, height=10)
  message("Saved: ", filename)
  
}

#candidate windows
## ---- COORDINATE CONVENTION ----
## Two conventions coexist in this script, inherited from vcftools:
##   pi_all / fst_all : BIN_START, BIN_END are 1-based INCLUSIVE.
##   tajD_all         : BIN_START is 0-based (raw vcftools, NOT adjusted above;
##                      the +1 is folded into mid_window only).
##
## File naming, applied to every coordinate file this block writes:
##   *_coord_1based.tsv / .txt      : 1-based inclusive. For vcftools --from-bp/--to-bp,
##                                    data.table joins vs VCF POS, and reporting.
##   *_coord_0based.bed / .bedgraph : true 0-based half-open. For bedtools and IGV ONLY.
##
## Conversion rule (1-based -> BED): bed_start = start - 1 ; end unchanged.
## bedGraph IS BED-spec, so bedgraphs are 0-based only - there is no 1-based variant.
## tajD needs NO conversion: it is already 0-based. Converting it would double-shift.

to_bed0 <- function(df, start_col = "BIN_START") {
  df[[start_col]] <- as.integer(df[[start_col]]) - 1L
  df
}

## checks a 1-based frame against its derived 0-based counterpart
assert_pair <- function(d1, d0, start_col = "BIN_START", end_col = "BIN_END") {
  stopifnot(identical(as.integer(d1[[end_col]]), as.integer(d0[[end_col]])))      # end unchanged
  stopifnot(all(as.integer(d1[[start_col]]) - 1L == as.integer(d0[[start_col]]))) # start offset by 1
  stopifnot(all((d1[[end_col]] - d1[[start_col]] + 1L) ==
                  (d0[[end_col]] - d0[[start_col]])))                               # widths agree
  invisible(TRUE)
}

identify_candidate_windows <- function(fst_quantile = 0.95,
                                       pi_quantile  = 0.05,
                                       label        = "95thperc_Fst_5thperc_pi") {
  
  candidates_output_dir <- file.path(output_dir, paste0("candidate_windows_", label))
  dir.create(candidates_output_dir, showWarnings = FALSE, recursive = TRUE)
  
  bedgraph_candidates_output_dir <- file.path(candidates_output_dir, "bedgraph_candidate_windows_0base")
  txt_candidates_output_dir      <- file.path(candidates_output_dir, "txt_candidate_windows_1based")
  bed_candidates_output_dir      <- file.path(candidates_output_dir, "bed_0based_candidate_windows")
  tsv_1based_candidates_output_dir <- file.path(candidates_output_dir, "tsv_1based_candidate_windows")
  for (d in c(bedgraph_candidates_output_dir, txt_candidates_output_dir,
              bed_candidates_output_dir, tsv_1based_candidates_output_dir)) {
    dir.create(d, showWarnings = FALSE, recursive = TRUE)
  }
  
  ### ---- everything from here is your block, unchanged, except the two
  ###      quantile() calls now use fst_quantile / pi_quantile ----
  
  for (grp in unique(pi_all$group)) {
    pi_sub <- pi_all[pi_all$group == grp, c("CHROM", "BIN_START", "BIN_END", "PI")]
    write.table(to_bed0(pi_sub),
                file.path(bedgraph_candidates_output_dir, paste0("pi_", grp, "_coord_0based.bedgraph")),
                sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
  }
  
  for (grp in unique(tajD_all$group)) {
    tajD_sub <- tajD_all[tajD_all$group == grp, c("CHROM", "BIN_START", "mid_window", "TajimaD")]
    tajD_sub$BIN_END <- as.integer(tajD_sub$BIN_START) + as.integer(window_size)
    write.table(tajD_sub[, c("CHROM", "BIN_START", "BIN_END", "TajimaD")],
                file.path(bedgraph_candidates_output_dir, paste0("tajD_", grp, "_coord_0based.bedgraph")),
                sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
  }
  
  candidate_summary <- list()
  
  for (comp in comparisons) {
    
    groups  <- strsplit(comp, "_vs_")[[1]]
    pi_sub  <- pi_all[pi_all$group %in% groups, c("CHROM", "BIN_START", "mid_window", "PI", "group")]
    fst_sub <- fst_all[fst_all$comparison == comp,
                       c("CHROM", "BIN_START", "BIN_END", "mid_window", "WEIGHTED_FST")]
    
    fst_bg <- fst_sub[, c("CHROM", "BIN_START", "BIN_END", "WEIGHTED_FST")]
    write.table(to_bed0(fst_bg),
                file.path(bedgraph_candidates_output_dir, paste0("fst_", comp, "_coord_0based.bedgraph")),
                sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
    
    pi_avg <- pi_sub %>%
      group_by(CHROM, mid_window) %>%
      summarise(median_PI = median(PI, na.rm = TRUE), .groups = "drop")
    
    fst_only <- pi_quantile >= 1   # TRUE = FST alone defines candidates
    
    if (fst_only) {
      # keep every FST window; pi attached afterwards for reporting only (NA where absent)
      pi_fst <- merge(fst_sub, pi_avg, by = c("CHROM", "mid_window"), all.x = TRUE)
      pi_threshold  <- NA_real_
      fst_threshold <- quantile(pi_fst$WEIGHTED_FST, fst_quantile, na.rm = TRUE)
      candidate_windows <- pi_fst[pi_fst$WEIGHTED_FST >= fst_threshold, ]
    } else {
      # unchanged: both criteria, window must have a pi value
      pi_fst <- merge(pi_avg, fst_sub, by = c("CHROM", "mid_window"))
      pi_threshold  <- quantile(pi_fst$median_PI,    pi_quantile,  na.rm = TRUE)
      fst_threshold <- quantile(pi_fst$WEIGHTED_FST, fst_quantile, na.rm = TRUE)
      candidate_windows <- pi_fst[pi_fst$median_PI <= pi_threshold &
                                    pi_fst$WEIGHTED_FST >= fst_threshold, ]
    }
    
    n_candidates <- nrow(candidate_windows)
    
    write.table(
      candidate_windows[, c("CHROM", "BIN_START", "BIN_END", "median_PI", "WEIGHTED_FST")],
      file.path(txt_candidates_output_dir, paste0("candidate_windows_", comp, "_coord_1based.txt")),
      sep = "\t", quote = FALSE, row.names = FALSE, col.names = TRUE)
    
    cand_1b <- candidate_windows[, c("CHROM", "BIN_START", "BIN_END")]
    cand_0b <- to_bed0(cand_1b)
    
    if (n_candidates > 0) {
      assert_pair(cand_1b, cand_0b)
      w <- cand_1b$BIN_END - cand_1b$BIN_START + 1L
      if (any(w != window_size)) {
        warning(sprintf("%s: %d candidate window(s) not %d bp (widths: %s) - verify these are contig-terminal",
                        comp, sum(w != window_size), window_size,
                        paste(unique(w[w != window_size]), collapse = ",")))
      }
    }
    
    write.table(cand_1b,
                file.path(tsv_1based_candidates_output_dir, paste0("candidate_windows_", comp, "_coord_1based.tsv")),
                sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
    
    write.table(cand_0b,
                file.path(bed_candidates_output_dir, paste0("candidate_windows_", comp, "_coord_0based.bed")),
                sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
    
    candidate_summary[[comp]] <- data.frame(
      comparison = comp, n_windows = nrow(pi_fst),
      fst_threshold = fst_threshold, pi_threshold = pi_threshold,
      n_candidates = n_candidates)
    
    message(sprintf("%s: pi_threshold=%.4f, fst_threshold=%.4f, %d candidate windows written",
                    comp, pi_threshold, fst_threshold, n_candidates))
  }
  
  candidate_summary <- bind_rows(candidate_summary)
  write.table(candidate_summary,
              file.path(candidates_output_dir, "candidate_windows_summary.txt"),
              sep = "\t", quote = FALSE, row.names = FALSE)
  
}

identify_candidate_windows()                      # your current 95/5 run
identify_candidate_windows(fst_quantile= 0.95, pi_quantile = 1, label="only_95thperc_Fst")
#


make_comparison_plot_shaded <- function(comparison_name, fst_data, pi_data, tajD_data, candidate_windows) {
  
  groups <- strsplit(comparison_name, "_vs_")[[1]]
  group1 <- groups[1]
  group2 <- groups[2]
  
  fst_sub  <- fst_data[fst_data$comparison == comparison_name, ]
  pi_sub   <- pi_data[pi_data$group %in% c(group1, group2), ]
  tajD_sub <- tajD_data[tajD_data$group %in% c(group1, group2), ]
  
  # candidate windows are drawn first so they sit behind the lines
  shade <- geom_rect(data=candidate_windows, inherit.aes=FALSE,
                     aes(xmin=BIN_START, xmax=BIN_END, ymin=-Inf, ymax=Inf),
                     fill="grey50", alpha=0.3)
  
  # FST panel
  p_fst <- ggplot(fst_sub, aes(x=mid_window, y=WEIGHTED_FST)) +
    shade +
    geom_line(color="black", linewidth=0.5) +
    facet_wrap(~CHROM, scales="free_x", nrow=1) +
    scale_x_continuous(labels=scales::comma) +
    labs(x=NULL, y="Fst",
         title=pretty_comparison(comparison_name)) +
    theme_bw() +
    theme(strip.text=element_blank(),
          strip.background=element_blank(),
          axis.text=element_text(size=12),
          axis.title=element_text(size=14),
          plot.title=element_text(face="bold", size=14))
  
  # pi panel
  p_pi <- ggplot(pi_sub, aes(x=mid_window, y=PI, color=group)) +
    shade +
    geom_line(linewidth=0.5) +
    scale_color_manual(values=group_colors,
                       labels=pretty_group) +
    facet_wrap(~CHROM, scales="free_x", nrow=1) +
    scale_x_continuous(labels=scales::comma) +
    labs(x=NULL, y="pi", color=NULL) +
    theme_bw() +
    theme(strip.text=element_blank(),
          strip.background=element_blank(),
          axis.text=element_text(size=12),
          axis.title=element_text(size=14),
          legend.position="top",
          legend.text=element_text(size=14))
  
  # Tajima's D panel
  p_tajD <- ggplot(tajD_sub, aes(x=mid_window, y=TajimaD, color=group)) +
    shade +
    geom_line(linewidth=0.5) +
    geom_hline(yintercept=0, color="grey50", linetype="dashed", linewidth=0.3) +
    scale_color_manual(values=group_colors,
                       labels=pretty_group) +
    facet_wrap(~CHROM, scales="free_x", nrow=1) +
    scale_x_continuous(labels=scales::comma) +
    labs(x="Position (bp)", y="Tajima's D", color=NULL) +
    theme_bw() +
    theme(strip.text=element_blank(),
          strip.background=element_blank(),
          axis.text=element_text(size=12),
          axis.title=element_text(size=14),
          legend.position="top",
          legend.text=element_text(size=14))
  
  p_fst / p_pi / p_tajD +
    plot_layout(heights=c(1, 1, 1))
}

plot_candidates_shaded <- function(label = "95thperc_Fst_5thperc_pi") {
  
  set_dir <- file.path(output_dir, paste0("candidate_windows_", label))
  cand_dir   <- file.path(set_dir, "txt_candidate_windows_1based")
  shaded_dir <- file.path(set_dir, paste0("shaded_plots_", window_label))
  dir.create(shaded_dir, showWarnings = FALSE, recursive = TRUE)
  
  for (comp in comparisons) {
    
    candidate_file <- file.path(cand_dir, paste0("candidate_windows_", comp, "_coord_1based.txt"))
    
    if (!file.exists(candidate_file)) {
      message("[", label, "] No candidate window file for ", comp, " - skipping.")
      next
    }
    
    candidate_windows <- read.table(candidate_file, header = TRUE, sep = "\t")
    
    if (nrow(candidate_windows) == 0) {
      message("[", label, "] No candidate windows for ", comp, " - skipping.")
      next
    }
    
    p <- make_comparison_plot_shaded(comp, fst_all, pi_all, tajD_all, candidate_windows)
    filename <- file.path(shaded_dir, paste0(window_label, "_fst_pi_tajD_shaded_", comp, ".pdf"))
    ggsave(filename, plot = p, width = 14, height = 13)
    message("Saved: ", filename)
  }
}

# run after the identify_candidate_windows() calls
plot_candidates_shaded("95thperc_Fst_5thperc_pi")
plot_candidates_shaded("only_95thperc_Fst")


#generate only 95th percentile Fst candidate windows; and plots with those shaded
#generate 95th percentile Fst and 5th pi candidate windows; and plots with those shaded
#save files to directories - only 95th; 95th and 5th; window medians;
#generate 5kb of the candidate windows; 95th; 95th and 5th
#plots zoomed? of candidate windows with snp count in 20kb window, and 5kb window; n_variants per comp
#maybe plot 5kb identified as per site? with genes down below?