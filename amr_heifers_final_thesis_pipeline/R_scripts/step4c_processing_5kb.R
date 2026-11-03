#!/usr/bin/env Rscript

# For every 20 kb candidate window (per comparison, per candidate set), take the
# 5 kb windows that sit inside it and report/plot:
#   FST, pi (per group), Tajima's D (per group), SNP counts, and a gene track.
#
#
# DESIGN NOTES
#  * 20 kb parents and 5 kb children are on the same 1-based grid, so children are
#    assigned to parents by an EQUI-join on (CHROM, BIN_START) against an expected
#    grid. No non-equi joins -> no overwritten join columns.
#  * Tajima's D BIN_START is 0-based in vcftools output. It is shifted to 1-based
#    ONCE, in the loader, so FST / pi / Tajima's D share one convention.
#  * vcftools omits windows without usable data. The expected grid makes those
#    visible (NA in tables, tick marks on plots) instead of silently absent.
#  * Coordinate files follow your naming rule: *_coord_1based.tsv (1-based
#    inclusive) and *_coord_0based.bed (true BED: start - 1).
# ==============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(readr)
  library(stringr)
  library(ggplot2)
  library(patchwork)
})

#args passed in from the sbatch wrapper, positional:
# [1] parent window size in bp   [2] child window size in bp
# [3] parent output dir (where the parent script wrote its candidate windows)
# [4] child fst dir   [5] child pi dir   [6] child tajD dir
# [7] cleaned 1527 GFF   [8] snpeff variants tsv [9] output dir
args <- commandArgs(trailingOnly = TRUE)

if (length(args) < 9) {
  stop("Usage: <parent_bp> <child_bp> <parent_output_dir> <fst_dir> <pi_dir> <tajD_dir> <gff> <snp_sites_tsv> <out_dir>")
}

options(scipen = 999)

#window sizes
parent_size  <- as.integer(args[1])
child_size   <- as.integer(args[2])
parent_label <- paste0(parent_size / 1000, "kb")
child_label  <- paste0(child_size  / 1000, "kb")

#child-window pop gen stats calculated by vcftools, passed in directly
folder_fst_child  <- args[4]
folder_pi_child   <- args[5]
folder_tajD_child <- args[6]

#where identify_candidate_windows() in the parent-size script wrote its output
parent_output_dir <- args[3]
candidate_sets    <- c("95thperc_Fst_5thperc_pi", "only_95thperc_Fst")

#cleaned 1527 GFF (no ##FASTA section)
gff_path <- args[7]

#all variant sites in the core VCF (one row per annotation, de-duplicated below).
#Used for the dataset-wide SNP count per child window.
snp_sites_file <- args[8]

#--- plotting constants: tune here, not on the command line ---
point_size      <- 3
x_pad_frac      <- 0.04   # fraction of the parent window added left and right of the x axis
y_pad_frac      <- 0.12   # fraction of the data range added above and below on each stat panel
show_gene_edges <- TRUE   # light dotted lines at gene starts/stops on every panel
label_char_bp   <- 130    # rough bp width of one gene-label character (label packing)
rug_dodge_frac  <- 0.05   # horizontal offset of rug ticks, as a fraction of the child window

out_root <- file.path(args[9],
                      paste0("step3_zoom_", child_label, "_in_", parent_label))

dir.create(out_root, showWarnings = FALSE, recursive = TRUE)

#fail early with a clear message rather than deep inside a read call
for (p in c(folder_fst_child, folder_pi_child, folder_tajD_child,
            parent_output_dir, gff_path, snp_sites_file)) {
  if (!file.exists(p)) stop("Path does not exist: ", p)
}

# --- shared labels/colours (same definitions as the 20 kb script) --------------
group_colors <- c(
  "SMN_TET_wARG"   = "darkorange",
  "SMN_TET_no_ARG" = "steelblue",
  "AMP_CHL_SMN"    = "firebrick",
  "susceptible"    = "darkgreen"
)
group_labels <- c(
  "SMN_TET_wARG"   = "SMN-TET with ARGs",
  "SMN_TET_no_ARG" = "SMN-TET without ARGs",
  "AMP_CHL_SMN"    = "AMP-CHL-SMN",
  "susceptible"    = "Pan-susceptible"
)
pretty_group <- function(x) {
  out <- unname(group_labels[x])
  ifelse(is.na(out), gsub("_", " ", x), out)
}
pretty_comparison <- function(comp) {
  vapply(comp, function(cn) paste(pretty_group(strsplit(cn, "_vs_")[[1]]), collapse = " vs "),
         character(1), USE.NAMES = FALSE)
}

# same seven clean-up rules as the 20 kb / 5 kb scripts
clean_comparison <- function(x) {
  x <- gsub("_sus$", "_susceptible", x)
  x <- gsub("_sus_", "_susceptible_", x)
  x <- gsub("SMN_TETnoARG", "SMN_TET_no_ARG", x)
  x <- gsub("SMN_TETwARG", "SMN_TET_wARG", x)
  x <- gsub("^fst_", "", x)
  x <- gsub("SMNTETwARG", "SMN_TET_wARG", x)
  x <- gsub("SMNTETnoARG", "SMN_TET_no_ARG", x)
  x
}

# ------------------------------------------------------------------------------
# 2. LOAD 5 kb vcftools OUTPUT
# ------------------------------------------------------------------------------
load_vcftools_stats <- function(window_size, folder_fst, folder_pi, folder_tajD) {
  
  rd <- function(folder, pattern, tag_fun) {
    files <- list.files(folder, pattern = pattern, full.names = TRUE)
    if (length(files) == 0) stop("No files matching ", pattern, " in ", folder)
    rbindlist(lapply(files, function(f) {
      d <- as.data.table(read.table(f, header = TRUE, stringsAsFactors = FALSE,
                                    na.strings = c("NA", "nan", "-nan", "NaN")))
      d[, tag := tag_fun(basename(f))]
      d
    }), use.names = TRUE, fill = TRUE)
  }
  need <- function(d, cols, nm) {
    miss <- setdiff(cols, names(d))
    if (length(miss)) stop(nm, ": missing column(s) ", paste(miss, collapse = ", "),
                           " (found: ", paste(names(d), collapse = ", "), ")")
  }
  
  fst <- rd(folder_fst, "\\.windowed\\.weir\\.fst$",
            function(b) clean_comparison(sub("\\.windowed\\.weir\\.fst$", "", b)))
  setnames(fst, "tag", "comparison")
  need(fst, c("CHROM", "BIN_START", "BIN_END", "N_VARIANTS", "WEIGHTED_FST"), "FST")
  
  pi <- rd(folder_pi, "\\.windowed\\.pi$",
           function(b) gsub("pi_stats_|\\.windowed\\.pi", "", b))
  setnames(pi, "tag", "group")
  need(pi, c("CHROM", "BIN_START", "BIN_END", "N_VARIANTS", "PI"), "pi")
  
  taj <- rd(folder_tajD, "\\.Tajima\\.D$",
            function(b) gsub("tajimasD_stats_|\\.Tajima\\.D", "", b))
  setnames(taj, "tag", "group")
  need(taj, c("CHROM", "BIN_START", "TajimaD"), "TajimaD")
  taj <- taj[group != "tajimasD_stats"]
  if (!"N_SNPS" %in% names(taj)) {
    warning("TajimaD files have no N_SNPS column; per-group Tajima SNP counts will be NA")
    taj[, N_SNPS := NA_integer_]
  }
  
  # drop windows without a value (vcftools writes nan for undefined windows)
  fst <- fst[!is.na(WEIGHTED_FST)]
  pi  <- pi[!is.na(PI)]
  taj <- taj[!is.na(TajimaD)]
  
  # ---- coordinate convention: everything 1-based inclusive ----
  fst[, `:=`(BIN_START = as.integer(BIN_START), BIN_END = as.integer(BIN_END))]
  pi[,  `:=`(BIN_START = as.integer(BIN_START), BIN_END = as.integer(BIN_END))]
  taj[, BIN_START_raw := as.integer(BIN_START)]                  # 0-based in vcftools output
  taj[, `:=`(BIN_START = BIN_START_raw + 1L,
             BIN_END   = BIN_START_raw + as.integer(window_size))]
  
  # ---- grid checks: all bins must start at 1, window_size+1, ... ----
  for (nm in c("fst", "pi", "taj")) {
    d <- get(nm)
    if (any((d$BIN_START - 1L) %% window_size != 0L))
      stop(nm, ": BIN_START values are not on a ", window_size, " bp grid (1-based)")
  }
  stopifnot(!anyDuplicated(fst[, .(comparison, CHROM, BIN_START)]),
            !anyDuplicated(pi[,  .(group,      CHROM, BIN_START)]),
            !anyDuplicated(taj[, .(group,      CHROM, BIN_START)]))
  
  list(fst = fst, pi = pi, taj = taj)
}

# ------------------------------------------------------------------------------
# 3. 20 kb CANDIDATE WINDOWS  ->  expected 5 kb grid
# ------------------------------------------------------------------------------
read_candidates <- function(label) {
  cand_dir <- file.path(parent_output_dir, paste0("candidate_windows_", label),
                        "txt_candidate_windows_1based")
  files <- list.files(cand_dir, pattern = "^candidate_windows_.*_coord_1based\\.txt$",
                      full.names = TRUE)
  if (length(files) == 0) stop("No candidate files in ", cand_dir)
  
  skipped <- character(0)
  out <- rbindlist(lapply(files, function(f) {
    comp <- sub("_coord_1based\\.txt$", "", sub("^candidate_windows_", "", basename(f)))
    d <- as.data.table(read_tsv(f, progress = FALSE, col_types = cols(
      CHROM = col_character(), BIN_START = col_integer(), BIN_END = col_integer(),
      median_PI = col_double(), WEIGHTED_FST = col_double())))
    if (nrow(d) == 0) { skipped <<- c(skipped, comp); return(NULL) }
    d[, comparison := comp]
    d
  }), use.names = TRUE, fill = TRUE)
  
  if (length(skipped))
    message("[", label, "] no candidate windows for: ", paste(skipped, collapse = ", "))
  if (is.null(out) || nrow(out) == 0) return(list(data = NULL, files = files))
  
  setnames(out, c("BIN_START", "BIN_END"), c("cand_start", "cand_end"))
  out[, window_id := gsub("[^A-Za-z0-9._-]", "_",
                          paste0(comparison, "__", CHROM, "__", cand_start, "-", cand_end))]
  stopifnot(!anyDuplicated(out$window_id))
  if (any((out$cand_start - 1L) %% child_size != 0L))
    stop("[", label, "] candidate window starts are not on the ", child_size, " bp grid")
  list(data = out, files = files)
}

make_grid <- function(cand) {
  cand[, {
    s <- as.integer(seq.int(cand_start, cand_end, by = child_size))
    list(child_start = s, child_end = pmin(s + child_size - 1L, cand_end))
  }, by = .(comparison, window_id, CHROM, cand_start, cand_end)]
}

# ------------------------------------------------------------------------------
# 4. DATASET-WIDE SNP COUNT per 5 kb bin (all isolates, comparison-independent)
# ------------------------------------------------------------------------------
load_site_counts <- function(path) {
  stopifnot(file.exists(path))
  raw <- read_tsv(path, skip = 1, progress = FALSE,
                  col_names = c("contig", "position", "ref", "alt", "effect",
                                "impact", "gene", "hgvs_c", "hgvs_p"),
                  col_types = cols_only(contig = col_character(), position = col_integer()))
  sites <- unique(as.data.table(raw)[, .(CHROM = contig, POS = position)])
  message("Distinct variant sites in ", basename(path), ": ", nrow(sites))
  sites[, child_start := ((POS - 1L) %/% child_size) * child_size + 1L]
  sites[, .(n_sites_all = .N), by = .(CHROM, child_start)]
}

# ------------------------------------------------------------------------------
# 5. GFF -> features (gene track)
# ------------------------------------------------------------------------------
read_gff_features <- function(path) {
  if (!file.exists(path)) stop("GFF not found: ", path, "  (set gff_path in the config)")
  lines <- read_lines(path, progress = FALSE)
  lines <- lines[!startsWith(lines, "#") & nzchar(lines)]
  g <- as.data.table(read.table(text = lines, sep = "\t", quote = "", comment.char = "",
                                header = FALSE, fill = TRUE, colClasses = "character",
                                col.names = c("seqid", "source", "type", "start", "end",
                                              "score", "strand", "phase", "attributes")))
  g[, `:=`(start = as.integer(start), end = as.integer(end))]
  get_attr <- function(key) str_match(g$attributes, paste0("(?:^|;)", key, "=([^;]*)"))[, 2]
  g[, `:=`(locus_tag = get_attr("locus_tag"), gene_name = get_attr("gene"),
           product = get_attr("product"))]
  g[, label := fifelse(!is.na(gene_name) & gene_name != "", gene_name, locus_tag)]
  g[is.na(label), label := type]
  message("GFF feature types: ",
          paste(names(table(g$type)), table(g$type), sep = "=", collapse = ", "))
  g[!is.na(start) & !is.na(end)]
}

genes_for_windows <- function(parents, feats) {
  rbindlist(lapply(seq_len(nrow(parents)), function(i) {
    p <- parents[i]
    f <- feats[seqid == p$CHROM & end >= p$cand_start & start <= p$cand_end]
    if (nrow(f) == 0) return(NULL)
    f <- copy(f)
    f[, `:=`(window_id = p$window_id, comparison = p$comparison, CHROM = p$CHROM,
             cand_start = p$cand_start, cand_end = p$cand_end,
             partial = start < p$cand_start | end > p$cand_end)]
    f
  }))
}

# greedy interval packing; a label occupies at least label_nchar * char_bp
pack_rows <- function(start, end, label, char_bp, pad = 150) {
  mid  <- (start + end) / 2
  half <- pmax((end - start) / 2, nchar(label) * char_bp / 2)
  lo <- mid - half; hi <- mid + half
  row_end <- numeric(0)
  row <- integer(length(lo))
  for (k in order(lo)) {
    placed <- FALSE
    for (r in seq_along(row_end)) {
      if (lo[k] > row_end[r] + pad) { row[k] <- r; row_end[r] <- hi[k]; placed <- TRUE; break }
    }
    if (!placed) { row_end <- c(row_end, hi[k]); row[k] <- length(row_end) }
  }
  row
}

# ------------------------------------------------------------------------------
# 6. PLOT one 20 kb window
# ------------------------------------------------------------------------------
add_if <- function(cond, layer) if (cond) layer else NULL

make_zoom_plot <- function(wid, fst_j, pi_j, taj_j, gen_j, set_label) {
  
  d_fst <- fst_j[window_id == wid]
  d_pi  <- pi_j[window_id == wid]
  d_taj <- taj_j[window_id == wid]
  d_gen <- copy(gen_j[window_id == wid])
  
  comp   <- d_fst$comparison[1]
  groups <- strsplit(comp, "_vs_", fixed = TRUE)[[1]]
  # x range = candidate window plus padding on both sides so edge points / gene labels are not clipped
  x_pad  <- x_pad_frac * (d_fst$cand_end[1] - d_fst$cand_start[1] + 1)
  xr     <- c(d_fst$cand_start[1] - 0.5 - x_pad, d_fst$cand_end[1] + 0.5 + x_pad)
  edges  <- sort(unique(c(d_fst$child_start, d_fst$child_end + 1L))) - 0.5
  # fixed per-group horizontal offset so rug ticks for different groups
  # in the same bin sit side by side instead of on top of each other
  rug_offset <- function(g) {
    idx <- match(g, groups)
    (idx - (length(groups) + 1) / 2) * child_size * rug_dodge_frac
  }
  
  d_fst[, child_mid := (child_start + child_end) / 2]
  d_pi[,  child_mid := (child_start + child_end) / 2]
  d_taj[, child_mid := (child_start + child_end) / 2]
  
  gene_edges <- if (nrow(d_gen) > 0) unique(c(d_gen$start, d_gen$end)) else numeric(0)
  vlines <- function() Filter(Negate(is.null), list(
    geom_vline(xintercept = edges, linetype = "dashed", colour = "grey55", linewidth = 0.3),
    if (show_gene_edges && length(gene_edges) > 0)
      geom_vline(xintercept = gene_edges, linetype = "dotted", colour = "grey85", linewidth = 0.25)
  ))
  
  base_theme <- theme_bw() +
    theme(axis.text = element_text(size = 11), axis.title = element_text(size = 12),
          panel.grid.minor = element_blank())
  no_x <- theme(axis.text.x = element_blank(), axis.ticks.x = element_blank())
  rug_len <- unit(0.08, "npc")
  grp_scale <- scale_colour_manual(values = group_colors, limits = groups,
                                   labels = pretty_group, name = NULL, drop = FALSE)
  
  # ---- FST ----
  m_fst <- d_fst[is.na(WEIGHTED_FST)]
  p_fst <- ggplot(d_fst, aes(child_mid, WEIGHTED_FST)) + vlines() +
    geom_point(size = point_size, na.rm = TRUE) +
    add_if(nrow(m_fst) > 0, geom_rug(data = m_fst, aes(x = child_mid), inherit.aes = FALSE,
                                     sides = "b", colour = "black", linewidth = 1.0, length = rug_len)) +
    scale_x_continuous(labels = scales::comma, expand = c(0, 0)) +
    coord_cartesian(xlim = xr) +
    scale_y_continuous(expand = expansion(mult = y_pad_frac)) +
    labs(x = NULL, y = "Fst") + base_theme + no_x
  
  # ---- pi ----
  m_pi <- copy(d_pi[is.na(PI)])
  if (nrow(m_pi) > 0) m_pi[, rug_x := child_mid + rug_offset(group)]
  p_pi <- ggplot(d_pi, aes(child_mid, PI, colour = group)) + vlines() +
    geom_point(size = point_size, na.rm = TRUE) +
    add_if(nrow(m_pi) > 0, geom_rug(data = m_pi, aes(x = rug_x, colour = group), inherit.aes = FALSE,
                                    sides = "b", linewidth = 1.0, length = rug_len)) +
    grp_scale +
    scale_x_continuous(labels = scales::comma, expand = c(0, 0)) +
    coord_cartesian(xlim = xr) +
    scale_y_continuous(expand = expansion(mult = y_pad_frac)) +
    labs(x = NULL, y = "pi") + base_theme + no_x
  
  # ---- Tajima's D ----
  m_taj <- copy(d_taj[is.na(TajimaD)])
  if (nrow(m_taj) > 0) m_taj[, rug_x := child_mid + rug_offset(group)]
  p_taj <- ggplot(d_taj, aes(child_mid, TajimaD, colour = group)) + vlines() +
    geom_hline(yintercept = 0, colour = "grey50", linetype = "dashed", linewidth = 0.3) +
    geom_point(size = point_size, na.rm = TRUE) +
    add_if(nrow(m_taj) > 0, geom_rug(data = m_taj, aes(x = rug_x, colour = group), inherit.aes = FALSE,
                                     sides = "b", linewidth = 1.0, length = rug_len)) +
    grp_scale +
    scale_x_continuous(labels = scales::comma, expand = c(0, 0)) +
    coord_cartesian(xlim = xr) +
    scale_y_continuous(expand = expansion(mult = y_pad_frac)) +
    labs(x = NULL, y = "Tajima's D") + base_theme + no_x
  
  # ---- SNP counts: dataset-wide (hollow) vs this comparison's FST sites (filled) ----
  s_all  <- "core genome SNPs"
  s_comp <- "this comparison's SNPs"
  n_long <- rbindlist(list(
    d_fst[, .(child_mid, n = n_sites_all, series = s_all)],
    d_fst[!is.na(n_variants_fst), .(child_mid, n = n_variants_fst, series = s_comp)]))
  n_long[, series := factor(series, levels = c(s_all, s_comp))]
  p_n <- ggplot(n_long, aes(child_mid, n, shape = series, size = series, colour = series)) + vlines() +
    geom_point(stroke = 0.9) +
    scale_shape_manual(values = c(1, 16), name = NULL) +
    scale_size_manual(values = c(point_size + 1.5, point_size), name = NULL) +
    scale_colour_manual(values = c("grey35", "black"), name = NULL) +
    scale_x_continuous(labels = scales::comma, expand = c(0, 0)) +
    scale_y_continuous(limits = c(0, NA), expand = expansion(mult = y_pad_frac)) +
    coord_cartesian(xlim = xr) +
    labs(x = NULL, y = "SNPs per 5 kb bin") + base_theme + no_x
  
  # ---- gene track ----
  if (nrow(d_gen) > 0) {
    d_gen[, `:=`(xs = pmax(start, cand_start), xe = pmin(end, cand_end))]
    d_gen[, row := pack_rows(xs, xe, label, label_char_bp)]
    d_gen[, box_fill := fifelse(partial, "grey65", "black")]
    max_row <- max(d_gen$row)
    p_gen <- ggplot(d_gen) + vlines() +
      geom_rect(aes(xmin = xs - 0.5, xmax = xe + 0.5, ymin = row - 0.35, ymax = row + 0.15, fill = box_fill),
                colour = NA) +
      scale_fill_identity() +
      geom_text(aes(x = (xs + xe) / 2, y = row + 0.2, label = label), size = 3, vjust = 0) +
      scale_x_continuous(labels = scales::comma, expand = c(0, 0)) +
      coord_cartesian(xlim = xr, ylim = c(0.2, max_row + 1.2), expand = FALSE) +
      labs(x = "Position (bp)", y = NULL) + base_theme +
      theme(axis.text.y = element_blank(), axis.ticks.y = element_blank(), panel.grid = element_blank())
    gen_height <- 0.35 + 0.45 * max_row
  } else {
    p_gen <- ggplot() + theme_void()
    gen_height <- 0.3
  }
  
  cap <- paste0("Dashed grey: 5 kb bin edges. Ticks along the bottom of a panel: bin with no value from vcftools ",
                "(no usable sites, or nan). Hollow circle: variant sites in the core VCF (all isolates); ",
                "filled: sites used for this comparison's FST. Grey gene box: gene extends beyond the window.")
  ttl <- pretty_comparison(comp)
  n_win_all  <- sum(d_fst$n_sites_all, na.rm = TRUE)
  n_win_comp <- sum(d_fst$n_variants_fst, na.rm = TRUE)
  sub <- paste0(scales::comma(d_fst$cand_start[1]), "-", scales::comma(d_fst$cand_end[1]),
                "bp  (", parent_label, " candidate", ")\n",
                "SNPs in window: ", scales::comma(n_win_all), " (core genome); ",
                scales::comma(n_win_comp), " (this comparison)")
  
  (p_fst / p_pi / p_taj / p_n / p_gen) +
    plot_layout(heights = c(1, 1, 1, 0.8, gen_height), guides = "collect") +
    plot_annotation(title = ttl, subtitle = sub,
                    tag_levels = "A",
                    theme = theme(plot.title = element_text(face = "bold", size = 14),
                                  plot.subtitle = element_text(size = 12),
                                  plot.caption = element_text(size = 8, hjust = 0))) &
    theme(legend.position = "top", legend.text = element_text(size = 11),
          plot.tag.position = "topright",
          plot.tag = element_text(face = "bold", size = 13))
}

# ------------------------------------------------------------------------------
# 7. ONE CANDIDATE SET -> tables, BEDs, gene tables, plots, manifest
# ------------------------------------------------------------------------------
build_set <- function(label, stats, feats, site_counts) {
  
  rc <- read_candidates(label)
  if (is.null(rc$data)) { message("[", label, "] nothing to do"); return(invisible(NULL)) }
  cand <- rc$data
  
  miss_comp <- setdiff(unique(cand$comparison), unique(stats$fst$comparison))
  if (length(miss_comp)) stop("[", label, "] comparison(s) not in the 5 kb FST data: ",
                              paste(miss_comp, collapse = ", "))
  if (!all(unique(cand$CHROM) %in% feats$seqid))
    stop("[", label, "] candidate CHROM names not found in the GFF seqid column")
  
  set_out <- file.path(out_root, label)
  for (d in c("tables_1based", "beds_0based", "gene_tables_1based", "plots"))
    dir.create(file.path(set_out, d), showWarnings = FALSE, recursive = TRUE)
  
  grid <- make_grid(cand)
  grid <- merge(grid, site_counts, by = c("CHROM", "child_start"), all.x = TRUE)
  grid[is.na(n_sites_all), n_sites_all := 0L]
  
  # group expansion for the per-group statistics
  cg <- rbindlist(lapply(unique(cand$comparison), function(cm)
    data.table(comparison = cm, group = strsplit(cm, "_vs_", fixed = TRUE)[[1]])))
  absent <- setdiff(cg$group, c(stats$pi$group, stats$taj$group))
  if (length(absent)) warning("[", label, "] group(s) with no pi/TajimaD files: ", paste(absent, collapse = ", "))
  grid_g <- merge(grid, cg, by = "comparison", allow.cartesian = TRUE)
  
  fst_j <- merge(grid,
                 stats$fst[, .(comparison, CHROM, child_start = BIN_START, WEIGHTED_FST, n_variants_fst = N_VARIANTS)],
                 by = c("comparison", "CHROM", "child_start"), all.x = TRUE)
  pi_j  <- merge(grid_g,
                 stats$pi[, .(CHROM, group, child_start = BIN_START, PI, n_variants_pi = N_VARIANTS)],
                 by = c("CHROM", "group", "child_start"), all.x = TRUE)
  taj_j <- merge(grid_g,
                 stats$taj[, .(CHROM, group, child_start = BIN_START, TajimaD, n_snps_tajD = N_SNPS)],
                 by = c("CHROM", "group", "child_start"), all.x = TRUE)
  setorder(fst_j, comparison, window_id, child_start)
  setorder(pi_j,  comparison, window_id, child_start, group)
  setorder(taj_j, comparison, window_id, child_start, group)
  
  # ---- sanity checks (warnings, not stops: they test assumptions about vcftools) ----
  stopifnot(nrow(fst_j) == nrow(grid))
  viol <- fst_j[!is.na(n_variants_fst) & n_variants_fst > n_sites_all]
  if (nrow(viol) > 0) {
    warning("[", label, "] ", nrow(viol), " bin(s) where the comparison's N_VARIANTS exceeds the dataset-wide ",
            "site count. The two counts may not be on the same footing (different VCF?). See printed rows.")
    print(head(viol[, .(comparison, CHROM, child_start, n_sites_all, n_variants_fst)]))
  }
  message("[", label, "] ", uniqueN(grid$window_id), " parent windows, ", nrow(grid), " expected 5 kb bins; ",
          "with FST: ", sum(!is.na(fst_j$WEIGHTED_FST)), ", with any core-VCF site: ", sum(grid$n_sites_all > 0))
  
  # ---- wide tables ----
  pi_w  <- dcast(pi_j,  comparison + window_id + CHROM + child_start ~ group,
                 value.var = c("PI", "n_variants_pi"))
  taj_w <- dcast(taj_j, comparison + window_id + CHROM + child_start ~ group,
                 value.var = c("TajimaD", "n_snps_tajD"))
  key <- c("comparison", "window_id", "CHROM", "child_start")
  tab <- merge(fst_j[, .(comparison, window_id, CHROM, cand_start, cand_end, child_start, child_end,
                         n_sites_all, n_variants_fst, WEIGHTED_FST)], pi_w, by = key, all.x = TRUE)
  tab <- merge(tab, taj_w, by = key, all.x = TRUE)
  tab[, fst_reported := !is.na(WEIGHTED_FST)]
  setnames(tab, c("cand_start", "cand_end", "child_start", "child_end", "n_sites_all"),
           c("BIN_START_20kb", "BIN_END_20kb", "BIN_START_5kb", "BIN_END_5kb", "n_sites_all_isolates"))
  setorder(tab, comparison, window_id, BIN_START_5kb)
  
  win_sum <- fst_j[, .(n_bins_expected = .N,
                       n_bins_with_fst = sum(!is.na(WEIGHTED_FST)),
                       n_bins_with_any_site = sum(n_sites_all > 0),
                       sites_all_isolates = sum(n_sites_all),
                       sites_this_comparison = sum(n_variants_fst, na.rm = TRUE)),
                   by = .(comparison, window_id, CHROM, cand_start, cand_end)]
  write_tsv(win_sum, file.path(set_out, "tables_1based", "window_summary_coord_1based.tsv"))
  
  # ---- genes ----
  parents <- unique(cand[, .(comparison, window_id, CHROM, cand_start, cand_end)])
  gen_j <- genes_for_windows(parents, feats)
  if (is.null(gen_j)) gen_j <- data.table(window_id = character(0))
  
  # ---- per-comparison files ----
  for (cm in unique(cand$comparison)) {
    write_tsv(tab[comparison == cm],
              file.path(set_out, "tables_1based", paste0("5kb_windows_in_20kb_candidates_", cm, "_coord_1based.tsv")))
    bed <- unique(grid[comparison == cm, .(CHROM, start0 = child_start - 1L, end = child_end)])
    write.table(bed, file.path(set_out, "beds_0based", paste0("5kb_windows_in_20kb_candidates_", cm, "_coord_0based.bed")),
                sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
    if (nrow(gen_j) > 0 && cm %in% gen_j$comparison)
      write_tsv(gen_j[comparison == cm, .(window_id, CHROM, cand_start, cand_end, type, start, end, strand,
                                          locus_tag, gene_name, product, partial)],
                file.path(set_out, "gene_tables_1based", paste0("genes_in_20kb_candidates_", cm, "_coord_1based.tsv")))
  }
  
  # ---- plots ----
  for (wid in unique(grid$window_id)) {
    p <- make_zoom_plot(wid, fst_j, pi_j, taj_j, gen_j, label)
    f <- file.path(set_out, "plots", paste0("zoom_", child_label, "_", wid, ".pdf"))
    ggsave(f, plot = p, width = 12, height = 13)
    message("Saved: ", f)
  }
  
  # ---- manifest ----
  inputs <- c(rc$files, gff_path, snp_sites_file)
  md5 <- tools::md5sum(inputs)
  writeLines(c(
    paste("run_time_utc:", format(Sys.time(), tz = "UTC", usetz = TRUE)),
    paste("candidate_set:", label),
    paste("parent_size:", parent_size, " child_size:", child_size),
    paste("stats folders:", folder_fst_child, folder_pi_child, folder_tajD_child, sep = "\n  "),
    "", "input md5:", paste0("  ", md5, "  ", names(md5)),
    "", capture.output(sessionInfo())),
    file.path(set_out, "manifest.txt"))
  
  invisible(list(table = tab, summary = win_sum, genes = gen_j))
}

# ------------------------------------------------------------------------------
# 8. RUN
# ------------------------------------------------------------------------------
dir.create(out_root, showWarnings = FALSE, recursive = TRUE)
stats       <- load_vcftools_stats(child_size, folder_fst_child, folder_pi_child, folder_tajD_child)
site_counts <- load_site_counts(snp_sites_file)
feats       <- read_gff_features(gff_path)

results <- lapply(setNames(candidate_sets, candidate_sets), build_set,
                  stats = stats, feats = feats, site_counts = site_counts)

# ==============================================================================
# 9. ADDITION: 5 kb bins that themselves clear the 20 kb thresholds
#
# Duplicates each candidate set's outputs (minus plots/) into
#   <out_root>/<label>_passing_5kb/
# keeping only the 5 kb bins whose own FST (and, for the 95/5 set, own median pi)
# pass that comparison's 20 kb thresholds.
#
# Thresholds come from identify_candidate_windows()'s candidate_windows_summary.txt
# (per comparison, as everywhere else). Nothing above this block is modified.
# ==============================================================================

read_thresholds <- function(label) {
  f <- file.path(parent_output_dir, paste0("candidate_windows_", label),
                 "candidate_windows_summary.txt")
  if (!file.exists(f)) stop("[", label, "] threshold file not found: ", f)
  th <- as.data.table(read.table(f, header = TRUE, sep = "\t", stringsAsFactors = FALSE))
  need_cols <- c("comparison", "fst_threshold", "pi_threshold")
  miss <- setdiff(need_cols, names(th))
  if (length(miss)) stop("[", label, "] threshold file missing column(s): ",
                         paste(miss, collapse = ", "))
  th[, .(comparison, fst_threshold = as.numeric(fst_threshold),
         pi_threshold = as.numeric(pi_threshold))]
}

# median pi per 5 kb bin across the comparison's groups, matching how
# identify_candidate_windows() builds median_PI at 20 kb (na.rm = TRUE over
# whichever groups have a value). n_groups_pi_5kb records how many contributed.
add_median_pi_5kb <- function(tab) {
  out <- rbindlist(lapply(unique(tab$comparison), function(cm) {
    d    <- tab[comparison == cm]
    grps <- strsplit(cm, "_vs_", fixed = TRUE)[[1]]
    cols <- paste0("PI_", grps)
    cols <- cols[cols %in% names(d)]
    if (length(cols) == 0) {
      d[, `:=`(median_PI_5kb = NA_real_, n_groups_pi_5kb = 0L)]
    } else {
      m <- as.matrix(d[, ..cols])
      d[, `:=`(median_PI_5kb   = apply(m, 1, median, na.rm = TRUE),
               n_groups_pi_5kb = apply(m, 1, function(r) sum(!is.na(r))))]
      d[n_groups_pi_5kb == 0L, median_PI_5kb := NA_real_]   # median(na.rm) of all-NA is NaN
    }
    d
  }), use.names = TRUE, fill = TRUE)
  out
}

build_filtered_set <- function(label, res, feats) {
  
  if (is.null(res)) { message("[", label, "] parent set empty, nothing to filter"); return(invisible(NULL)) }
  
  tab <- copy(res$table)
  if (nrow(tab) == 0) { message("[", label, "] parent table empty"); return(invisible(NULL)) }
  
  th <- read_thresholds(label)
  miss_th <- setdiff(unique(tab$comparison), th$comparison)
  if (length(miss_th)) stop("[", label, "] no threshold row for: ", paste(miss_th, collapse = ", "))
  
  # parent (20 kb) values, for the side-by-side table
  cand <- read_candidates(label)$data
  par_vals <- unique(cand[, .(comparison, window_id,
                              median_PI_20kb = median_PI, WEIGHTED_FST_20kb = WEIGHTED_FST)])
  
  tab <- add_median_pi_5kb(tab)
  tab <- merge(tab, th,       by = "comparison",               all.x = TRUE)
  tab <- merge(tab, par_vals, by = c("comparison", "window_id"), all.x = TRUE)
  
  # ---- the filter ----
  # FST: must be present and >= threshold (a bin with no FST fails)
  # pi : only for sets with a pi threshold; must be computable and <= threshold
  tab[, pass_fst := !is.na(WEIGHTED_FST) & WEIGHTED_FST >= fst_threshold]
  tab[, pass_pi  := is.na(pi_threshold) |                      # FST-only set
        (!is.na(median_PI_5kb) & median_PI_5kb <= pi_threshold)]
  keep <- tab[pass_fst & pass_pi]
  
  message("[", label, "] ", nrow(keep), " of ", nrow(tab), " 5 kb bins pass the 20 kb thresholds",
          if (all(is.na(tab$pi_threshold))) " (FST only)" else "")
  if (nrow(keep) == 0) { message("[", label, "] no surviving bins, no folder written"); return(invisible(NULL)) }
  
  set_out <- file.path(out_root, paste0(label, "_passing_5kb"))
  for (d in c("tables_1based", "beds_0based", "gene_tables_1based"))
    dir.create(file.path(set_out, d), showWarnings = FALSE, recursive = TRUE)
  
  # ---- column order: both scales side by side ----
  pi_cols  <- grep("^PI_",           names(keep), value = TRUE)
  taj_cols <- grep("^TajimaD_",      names(keep), value = TRUE)
  nv_cols  <- grep("^n_variants_pi_|^n_snps_tajD_", names(keep), value = TRUE)
  setcolorder(keep, c("CHROM", "comparison", "window_id",
                      "BIN_START_20kb", "BIN_END_20kb", "median_PI_20kb", "WEIGHTED_FST_20kb",
                      "BIN_START_5kb", "BIN_END_5kb", "median_PI_5kb", "n_groups_pi_5kb",
                      "WEIGHTED_FST", "n_sites_all_isolates", "n_variants_fst",
                      "fst_threshold", "pi_threshold",
                      pi_cols, taj_cols, nv_cols))
  setnames(keep, "WEIGHTED_FST", "WEIGHTED_FST_5kb")
  setorder(keep, comparison, window_id, BIN_START_5kb)
  
  # ---- window summary, with a sparse-bin count ----
  win_sum <- keep[, .(n_bins_passing       = .N,
                      n_bins_passing_lt5_snps = sum(n_sites_all_isolates < 5),
                      min_snps_in_passing  = min(n_sites_all_isolates),
                      sites_all_isolates   = sum(n_sites_all_isolates),
                      sites_this_comparison = sum(n_variants_fst, na.rm = TRUE),
                      n_bins_pi_one_group  = sum(n_groups_pi_5kb == 1L)),
                  by = .(comparison, window_id, CHROM, BIN_START_20kb, BIN_END_20kb,
                         median_PI_20kb, WEIGHTED_FST_20kb)]
  setorder(win_sum, comparison, BIN_START_20kb)
  write_tsv(win_sum, file.path(set_out, "tables_1based", "window_summary_coord_1based.tsv"))
  
  # ---- genes overlapping the surviving bins only ----
  gen_j <- res$genes
  gen_keep <- if (!is.null(gen_j) && nrow(gen_j) > 0) {
    rbindlist(lapply(seq_len(nrow(keep)), function(i) {
      b <- keep[i]
      g <- gen_j[window_id == b$window_id & end >= b$BIN_START_5kb & start <= b$BIN_END_5kb]
      if (nrow(g) == 0) return(NULL)
      g <- copy(g)
      g[, `:=`(bin_start_5kb = b$BIN_START_5kb, bin_end_5kb = b$BIN_END_5kb)]
      g
    }))
  } else NULL
  
  # ---- per-comparison files ----
  for (cm in unique(keep$comparison)) {
    write_tsv(keep[comparison == cm],
              file.path(set_out, "tables_1based",
                        paste0("5kb_passing_in_20kb_candidates_", cm, "_coord_1based.tsv")))
    
    bed <- unique(keep[comparison == cm, .(CHROM, start0 = BIN_START_5kb - 1L, end = BIN_END_5kb)])
    setorder(bed, CHROM, start0)
    write.table(bed, file.path(set_out, "beds_0based",
                               paste0("5kb_passing_in_20kb_candidates_", cm, "_coord_0based.bed")),
                sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
    
    if (!is.null(gen_keep) && nrow(gen_keep) > 0 && cm %in% gen_keep$comparison)
      write_tsv(unique(gen_keep[comparison == cm,
                                .(window_id, CHROM, cand_start, cand_end, bin_start_5kb, bin_end_5kb,
                                  type, start, end, strand, locus_tag, gene_name, product, partial)]),
                file.path(set_out, "gene_tables_1based",
                          paste0("genes_in_passing_5kb_", cm, "_coord_1based.tsv")))
  }
  
  # ---- manifest ----
  th_lines <- apply(th, 1, function(r)
    paste0("  ", r[["comparison"]], ": fst>=", r[["fst_threshold"]], "  pi<=", r[["pi_threshold"]]))
  writeLines(c(
    paste("run_time_utc:", format(Sys.time(), tz = "UTC", usetz = TRUE)),
    paste("candidate_set:", label, "(5 kb bins passing the 20 kb thresholds)"),
    paste("parent_size:", parent_size, " child_size:", child_size),
    "thresholds applied (from candidate_windows_summary.txt, per comparison):",
    th_lines,
    "pi rule: median across the comparison's groups, na.rm = TRUE (matches the 20 kb step);",
    "         a bin with pi from only one group is retained - see n_groups_pi_5kb.",
    "", capture.output(sessionInfo())),
    file.path(set_out, "manifest.txt"))
  
  invisible(list(table = keep, summary = win_sum, genes = gen_keep))
}

filtered <- lapply(setNames(candidate_sets, candidate_sets),
                   function(lb) build_filtered_set(lb, results[[lb]], feats))
