# ==============================================================================
# variant_effect_candidate_windows.R
#
# Same effect-category bar chart as variant_effect_distribution.R, but for the
# variant sites that fall inside the 20 kb candidate windows, shown next to a
# genome-wide background computed for the SAME isolates.
#
# For each candidate set (95thperc_Fst_5thperc_pi, only_95thperc_Fst):
#   * one panel per comparison: candidate-window sites vs genome-wide sites,
#     both restricted to the isolates of that comparison's two groups
#   * one pooled panel: union of all candidate-window sites in the set, all isolates
#
# Counting rules (identical to variant_effect_distribution.R):
#  * One effect per site = the most severe annotation (impact HIGH > MODERATE > LOW >
#    MODIFIER; ties by `effect_priority`). Compound terms (a&b) -> first term.
#  * Multi-allelic sites: only annotations for ALT alleles carried by the isolates of
#    the set are eligible.
#  * A site is present in a set if >= 1 of its isolates carries a non-reference allele.
#  * A candidate window contains a site if CHROM matches and cand_start <= POS <= cand_end
#    (both 1-based inclusive, as in the vcftools window files and the VCF).
#  * Bars are PERCENT of that series' sites (candidate windows hold far fewer sites than
#    the genome); the site count is printed on the candidate bars.
#  * Descriptive only: no enrichment test is performed.
# ==============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
})

#args passed in from the sbatch wrapper, positional:
# [1] annotated VCF   [2] pop file dir   [3] parent output dir (2d)   [4] output dir
args <- commandArgs(trailingOnly = TRUE)

if (length(args) < 4) {
  stop("Usage: <annotated_vcf> <pop_dir> <parent_output_dir> <out_dir>")
}

vcf_path          <- args[1]
pop_dir           <- args[2]
parent_output_dir <- args[3]   # 2d output root; candidate_windows_<label>/ sits under it
out_dir           <- args[4]

#group names are taken from the .pop filenames, so adding or renaming a group
#needs no edit here - e.g. SMN_TET_no_ARG.pop -> "SMN_TET_no_ARG"
pop_groups <- sort(sub("\\.pop$", "", list.files(pop_dir, pattern = "\\.pop$")))
if (length(pop_groups) == 0L) stop("No .pop files found in ", pop_dir)
cat("Groups found: ", paste(pop_groups, collapse = ", "), "\n", sep = "")

#the two candidate-window filtering strategies written by 2d
candidate_sets <- c("95thperc_Fst_5thperc_pi", "only_95thperc_Fst")

#severity ordering used to pick ONE annotation per site: impact first, then this
#list as the tie-break within an impact level. Terms not listed rank last.
effect_priority <- c("stop_gained", "start_lost", "stop_lost", "frameshift_variant",
                     "splice_acceptor_variant", "splice_donor_variant", "missense_variant",
                     "initiator_codon_variant", "stop_retained_variant", "splice_region_variant",
                     "synonymous_variant", "start_retained_variant", "5_prime_UTR_variant",
                     "3_prime_UTR_variant", "non_coding_transcript_exon_variant",
                     "upstream_gene_variant", "downstream_gene_variant", "intergenic_region")
impact_levels <- c("HIGH", "MODERATE", "LOW", "MODIFIER")

#fail early with a clear message rather than deep inside a read call
for (p in c(vcf_path, pop_dir, parent_output_dir)) {
  if (!file.exists(p)) stop("Path does not exist: ", p)
}
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ------------------------------------------------------------------------------
# 1. READ VCF (CHROM, POS, ALT, INFO, genotypes)  -- same as variant_effect_distribution.R
# ------------------------------------------------------------------------------
if (grepl("\\.gz$", vcf_path)) stop("Please decompress the VCF first.")
if (!file.exists(vcf_path))    stop("VCF not found: ", vcf_path)

read_vcf_columns <- function(p) {
  con <- file(p, "r"); on.exit(close(con))
  repeat {
    l <- readLines(con, n = 1L)
    if (length(l) == 0L) stop("No #CHROM line found in ", p)
    if (startsWith(l, "#CHROM")) return(strsplit(l, "\t", fixed = TRUE)[[1]])
  }
}
cols       <- read_vcf_columns(vcf_path)
sample_ids <- cols[10:length(cols)]
stopifnot(length(sample_ids) > 0, !anyDuplicated(sample_ids))

vcf <- fread(vcf_path, skip = "#CHROM", header = TRUE,
             select = c(1L, 2L, 5L, 8L, 10:length(cols)),
             colClasses = list(character = c(1L, 5L, 8L)), showProgress = FALSE)
setnames(vcf, 1:4, c("CHROM", "POS", "ALT", "INFO"))
stopifnot(identical(names(vcf)[-(1:4)], sample_ids))

gt <- as.matrix(vcf[, ..sample_ids])
if (!is.numeric(gt)) stop("Genotype columns not numeric (missing calls?).")
if (anyNA(gt))       stop("NA genotypes present.")
rownames(gt) <- NULL
n_sites <- nrow(vcf)
cat("Sites: ", format(n_sites, big.mark = ","), "; isolates: ", length(sample_ids), "\n", sep = "")
if (anyDuplicated(vcf[, .(CHROM, POS)]) > 0L) stop("Duplicated CHROM+POS rows.")

vcf_pos   <- vcf$POS
chrom_idx <- split(seq_len(n_sites), vcf$CHROM)

# ------------------------------------------------------------------------------
# 2. PARSE ANN AND ALT ALLELES
# ------------------------------------------------------------------------------
has_ann <- grepl("(^|;)ANN=", vcf$INFO)
cat("Sites with an ANN field: ", format(sum(has_ann), big.mark = ","), " of ", format(n_sites, big.mark = ","), "\n", sep = "")
idx   <- which(has_ann)
ann   <- sub("^(.*;)?ANN=([^;]*).*$", "\\2", vcf$INFO[idx])
parts <- strsplit(ann, ",", fixed = TRUE)
annot <- data.table(site = rep(idx, lengths(parts)), raw = unlist(parts, use.names = FALSE))
annot[, c("allele", "effect", "impact") := tstrsplit(raw, "|", fixed = TRUE, keep = 1:3)]
annot[, raw := NULL]
annot[, effect := sub("&.*$", "", effect)]

unk_imp <- setdiff(unique(annot$impact), impact_levels)
if (length(unk_imp)) cat("WARNING: unexpected impact values (ranked last): ", paste(unk_imp, collapse = ", "), "\n", sep = "")
unk_eff <- setdiff(unique(annot$effect), effect_priority)
if (length(unk_eff)) cat("Effect terms not in effect_priority (ranked last within impact): ", paste(unk_eff, collapse = ", "), "\n", sep = "")
annot[, impact_rank := fifelse(impact %in% impact_levels, match(impact, impact_levels), length(impact_levels) + 1L)]
annot[, effect_rank := fifelse(effect %in% effect_priority, match(effect, effect_priority), length(effect_priority) + 1L)]

alt_split <- strsplit(vcf$ALT, ",", fixed = TRUE)
alt_long  <- data.table(site   = rep(seq_len(n_sites), lengths(alt_split)),
                        k      = sequence(lengths(alt_split)),
                        allele = unlist(alt_split, use.names = FALSE))
if (max(gt) > max(alt_long$k)) stop("A genotype refers to an ALT index that does not exist.")
setkey(annot, site, allele)

# ------------------------------------------------------------------------------
# 3. ONE EFFECT PER SITE FOR A SET OF ISOLATES (genome-wide)
# ------------------------------------------------------------------------------
classify_set <- function(ids) {
  g    <- gt[, ids, drop = FALSE]
  maxk <- max(alt_long$k)
  flag <- matrix(unlist(lapply(seq_len(maxk), function(k) rowSums(g == k) > 0L)), ncol = maxk)
  present_sites <- which(rowSums(g > 0L) > 0L)
  
  car <- copy(alt_long)
  car[, is_carried := flag[cbind(site, k)]]
  car <- car[is_carried == TRUE, .(site, allele)]
  
  m <- merge(annot, car, by = c("site", "allele"))
  setorder(m, site, impact_rank, effect_rank)
  best <- unique(m, by = "site")[, .(site, effect, impact)]
  
  unmatched <- setdiff(present_sites, best$site)
  if (length(unmatched))
    best <- rbind(best, data.table(site = unmatched, effect = "no_matching_annotation", impact = NA_character_))
  best <- best[site %in% present_sites]
  stopifnot(nrow(best) == length(present_sites), !anyDuplicated(best$site))
  best[]
}

# ------------------------------------------------------------------------------
# 4. POP FILES, GENOME-WIDE REFERENCES
# ------------------------------------------------------------------------------
read_pop <- function(g) {
  f <- file.path(pop_dir, paste0(g, ".pop"))
  if (!file.exists(f)) stop("Missing pop file: ", f)
  ids <- trimws(readLines(f, warn = FALSE)); ids <- ids[nzchar(ids)]
  miss <- setdiff(ids, sample_ids)
  if (length(miss)) stop("Isolates in ", g, ".pop not in the VCF header: ", paste(miss, collapse = ", "))
  ids
}
pops <- setNames(lapply(pop_groups, read_pop), pop_groups)
cat("Group sizes: ", paste(names(pops), lengths(pops), sep = "=", collapse = "  "), "\n", sep = "")

best_all <- classify_set(sample_ids)
cat("All isolates: ", format(nrow(best_all), big.mark = ","), " variant sites\n", sep = "")

best_cache <- list()      # genome-wide classification per comparison (isolates of its two groups)
best_for_comparison <- function(comp) {
  if (is.null(best_cache[[comp]])) {
    g <- strsplit(comp, "_vs_", fixed = TRUE)[[1]]
    if (length(g) != 2L || !all(g %in% pop_groups))
      stop("Comparison '", comp, "' does not split into two known groups (", paste(pop_groups, collapse = ", "), ").")
    best_cache[[comp]] <<- classify_set(unique(c(pops[[g[1]]], pops[[g[2]]])))
  }
  best_cache[[comp]]
}

# fixed effect order for every plot = descending counts in the genome-wide all-isolate set
effect_order <- best_all[, .N, by = effect][order(-N), effect]

# ------------------------------------------------------------------------------
# 5. CANDIDATE WINDOWS -> SITES
# ------------------------------------------------------------------------------
read_candidate_windows <- function(label) {
  cdir  <- file.path(parent_output_dir, paste0("candidate_windows_", label), "txt_candidate_windows_1based")
  files <- list.files(cdir, pattern = "^candidate_windows_.*_vs_.*_coord_1based\\.txt$", full.names = TRUE)
  if (length(files) == 0L) stop("No candidate files in ", cdir)
  skipped <- character(0)
  wins <- list()
  for (f in files) {
    comp <- sub("_coord_1based\\.txt$", "", sub("^candidate_windows_", "", basename(f)))
    d <- fread(f, colClasses = list(character = "CHROM"), showProgress = FALSE)
    miss <- setdiff(c("CHROM", "BIN_START", "BIN_END"), names(d))
    if (length(miss)) stop(basename(f), " lacks column(s): ", paste(miss, collapse = ", "))
    if (nrow(d) == 0L) { skipped <- c(skipped, comp); next }
    wins[[comp]] <- unique(d[, .(CHROM = as.character(CHROM), cand_start = as.integer(BIN_START),
                                 cand_end = as.integer(BIN_END))])
  }
  if (length(skipped)) message("[", label, "] no candidate windows for: ", paste(skipped, collapse = ", "))
  list(wins = wins, files = files)
}

sites_in_windows <- function(w) {
  out <- lapply(seq_len(nrow(w)), function(i) {
    ix <- chrom_idx[[w$CHROM[i]]]
    if (is.null(ix)) { message("  contig not in VCF: ", w$CHROM[i]); return(integer(0)) }
    ix[vcf_pos[ix] >= w$cand_start[i] & vcf_pos[ix] <= w$cand_end[i]]
  })
  sort(unique(unlist(out, use.names = FALSE)))
}

count_effects <- function(best) best[, .(n = .N), by = effect]
ns_syn_ratio <- function(tb) {
  s <- tb[effect == "synonymous_variant", sum(n)]; m <- tb[effect == "missense_variant", sum(n)]
  if (s == 0L) NA_real_ else m / s
}

# ------------------------------------------------------------------------------
# 6. ONE CANDIDATE SET
# ------------------------------------------------------------------------------
build_set <- function(label) {
  cw <- read_candidate_windows(label)
  if (length(cw$wins) == 0L) { message("[", label, "] nothing to do"); return(invisible(NULL)) }
  cat("\n[", label, "] comparisons with windows: ", paste(names(cw$wins), collapse = ", "), "\n", sep = "")
  
  panels <- list(); window_rows <- list()
  
  # per comparison
  site_union <- integer(0)
  for (comp in names(cw$wins)) {
    w    <- cw$wins[[comp]]
    s_in <- sites_in_windows(w)
    site_union <- union(site_union, s_in)
    bg   <- best_for_comparison(comp)
    cand <- bg[site %in% s_in]
    cat(sprintf("  %-34s windows=%3d  sites in windows=%5d  present in comparison=%5d  genome-wide=%s\n",
                comp, nrow(w), length(s_in), nrow(cand), format(nrow(bg), big.mark = ",")))
    panels[[comp]] <- list(cand = cand, bg = bg, n_windows = nrow(w), n_in_windows = length(s_in))
    window_rows[[comp]] <- w[, .(comparison = comp, CHROM, cand_start, cand_end,
                                 n_sites_all_isolates_in_window = vapply(seq_len(.N), function(i)
                                   length(sites_in_windows(w[i])), integer(1)))]
  }
  
  # pooled (union of sites; all isolates)
  pooled_cand <- best_all[site %in% site_union]
  panels <- c(list(`POOLED: all comparisons (all isolates)` = list(
    cand = pooled_cand, bg = best_all,
    n_windows = sum(vapply(cw$wins, nrow, integer(1))), n_in_windows = length(site_union))), panels)
  cat(sprintf("  %-34s sites in union of windows=%5d  present in any isolate=%5d\n",
              "POOLED", length(site_union), nrow(pooled_cand)))
  
  # long table
  long <- rbindlist(lapply(names(panels), function(p) {
    pl <- panels[[p]]
    rbind(count_effects(pl$cand)[, series := "Candidate windows"],
          count_effects(pl$bg)[,   series := "Genome-wide (same isolates)"])[, panel_id := p]
  }))
  all_eff <- c(effect_order, setdiff(unique(long$effect), effect_order))
  full <- CJ(panel_id = names(panels), series = c("Candidate windows", "Genome-wide (same isolates)"), effect = all_eff)
  full <- merge(full, long, by = c("panel_id", "series", "effect"), all.x = TRUE)
  full[is.na(n), n := 0L]
  full[, series_total := sum(n), by = .(panel_id, series)]
  full[, pct := ifelse(series_total > 0, 100 * n / series_total, NA_real_)]
  full[, effect := factor(effect, levels = all_eff)]
  full[, series := factor(series, levels = c("Candidate windows", "Genome-wide (same isolates)"))]
  
  lab <- vapply(names(panels), function(p) {
    pl <- panels[[p]]
    nc <- ns_syn_ratio(count_effects(pl$cand)); nb <- ns_syn_ratio(count_effects(pl$bg))
    paste0(p, "\n", pl$n_windows, " windows; ", nrow(pl$cand), " candidate sites vs ",
           format(nrow(pl$bg), big.mark = ","), " genome-wide\n",
           "NS/Syn: candidate ", ifelse(is.na(nc), "NA", sprintf("%.2f", nc)),
           " | genome ", ifelse(is.na(nb), "NA", sprintf("%.2f", nb)))
  }, character(1))
  full[, panel := factor(lab[panel_id], levels = lab)]
  
  # ---- write ----
  sdir <- file.path(out_dir, label)
  dir.create(file.path(sdir, "tables"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(sdir, "plots"),  recursive = TRUE, showWarnings = FALSE)
  
  fwrite(full[, .(panel = panel_id, series, effect, n_sites = n, pct_of_series_sites = round(pct, 2), series_total)][order(panel, series, effect)],
         file.path(sdir, "tables", paste0("variant_effect_counts_candidate_windows_", label, ".tsv")), sep = "\t")
  fwrite(rbindlist(window_rows),
         file.path(sdir, "tables", paste0("sites_per_candidate_window_", label, "_coord_1based.tsv")), sep = "\t")
  
  # ---- plot ----
  p <- ggplot(full, aes(effect, pct, fill = series)) +
    geom_col(position = position_dodge(width = 0.8), width = 0.75) +
    geom_text(data = full[series == "Candidate windows" & n > 0],
              aes(label = scales::comma(n)), position = position_dodge(width = 0.8),
              vjust = -0.4, size = 2.8, show.legend = FALSE) +
    scale_fill_manual(values = c("Candidate windows" = "grey20", "Genome-wide (same isolates)" = "grey75"), name = NULL) +
    scale_y_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.12))) +
    facet_wrap(~panel, ncol = 2) +
    labs(x = NULL, y = "Percent of variant sites in the series",
         title = paste0("Variant effects in 20 kb candidate windows (", label, ")"),
         caption = paste0("One effect per site (most severe annotation). Numbers above dark bars = candidate-window sites. ",
                          "Descriptive only; no enrichment test.")) +
    theme_bw() +
    theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 9), legend.position = "top",
          panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
          strip.text = element_text(size = 9, hjust = 0))
  n_rows <- ceiling(length(panels) / 2)
  ggsave(file.path(sdir, "plots", paste0("variant_effects_candidate_windows_", label, ".pdf")),
         p, width = 14, height = 1.5 + 3.6 * n_rows, limitsize = FALSE)
  
  invisible(list(full = full, files = cw$files))
}

# ------------------------------------------------------------------------------
# 7. RUN + MANIFEST
# ------------------------------------------------------------------------------
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
results <- lapply(candidate_sets, build_set)
names(results) <- candidate_sets

cand_files <- unlist(lapply(results, function(r) if (is.null(r)) NULL else r$files))
writeLines(c(
  paste("date:", format(Sys.time())),
  paste("vcf:", normalizePath(vcf_path), "md5:", unname(tools::md5sum(vcf_path))),
  paste("candidate_sets:", paste(candidate_sets, collapse = ", ")),
  "candidate files (md5):", paste(" ", cand_files, unname(tools::md5sum(cand_files))),
  "", capture.output(sessionInfo())),
  file.path(out_dir, "manifest.txt"))
cat("\nDone. Output in: ", normalizePath(out_dir), "\n", sep = "")
