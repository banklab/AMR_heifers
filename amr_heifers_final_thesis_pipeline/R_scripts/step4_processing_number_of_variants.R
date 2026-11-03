# ==============================================================================
# genome_wide_variant_distribution.R
#
# Whole-genome distribution of variant sites (bar plots, fixed-width bins).
#   Option 1: all variant sites in the core VCF (all isolates), per contig.
#   Option 2: per group (.pop file): a site counts for a group if AT LEAST ONE
#             isolate of that group carries a non-reference allele (GT > 0).
#
# Input : core_annotated.vcf  (haploid; one genotype per isolate; 0 = reference
#         1527 allele, 1/2/3 = ALT index). Only CHROM, POS and the genotype
#         columns are used. The ANN/INFO column is not read.
# Coordinates: VCF POS is 1-based. Tables written here are 1-based inclusive
#         (bin_start..bin_end) and are named *_coord_1based.tsv.
# ==============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
})

# ------------------------------------------------------------------------------
# 0. CONFIG  (edit these)
# ------------------------------------------------------------------------------
setwd("/Users/amoriki/Desktop/Code/MSc/Thesis/Code")

vcf_path      <- "./fromVSCode/core_annotated.vcf"           # plain-text VCF (not .gz)
pop_dir       <- "./fromVSCode/strains_gene_sus_list"        # folder holding the .pop files
pop_groups    <- c("AMP_CHL_SMN", "SMN_TET_no_ARG", "SMN_TET_wARG", "susceptible")  # file stems
bin_size      <- 20000L                                 # bp per bar
min_contig_bp <- 100000L                                # contigs shorter than this are only listed in the table
out_dir       <- "step4_genome_wide_variant_distribution"

# ------------------------------------------------------------------------------
# 1. READ THE VCF (header first, then CHROM/POS/genotypes only)
# ------------------------------------------------------------------------------
if (grepl("\\.gz$", vcf_path)) stop("Please decompress the VCF first (fread needs R.utils for .gz).")
if (!file.exists(vcf_path)) stop("VCF not found: ", vcf_path)

read_vcf_header <- function(p) {
  con <- file(p, "r"); on.exit(close(con))
  contig_lines <- character(0)
  repeat {
    l <- readLines(con, n = 1L)
    if (length(l) == 0L) stop("No #CHROM line found in ", p)
    if (startsWith(l, "##contig")) contig_lines <- c(contig_lines, l)
    if (startsWith(l, "#CHROM")) break
  }
  list(columns = strsplit(l, "\t", fixed = TRUE)[[1]], contig_lines = contig_lines)
}

hdr        <- read_vcf_header(vcf_path)
sample_ids <- hdr$columns[10:length(hdr$columns)]
stopifnot(length(sample_ids) > 0, !anyDuplicated(sample_ids))
cat("VCF samples (", length(sample_ids), "): ", paste(sample_ids, collapse = " "), "\n", sep = "")

vcf <- fread(vcf_path, skip = "#CHROM", header = TRUE,
             select = c(1L, 2L, 10:length(hdr$columns)),
             colClasses = list(character = 1L), showProgress = FALSE)
setnames(vcf, 1:2, c("CHROM", "POS"))
stopifnot(identical(names(vcf)[-(1:2)], sample_ids))

gt <- as.matrix(vcf[, ..sample_ids])
if (!is.numeric(gt)) stop("Genotype columns are not numeric (missing calls such as '.'?). Inspect the VCF.")
if (anyNA(gt))       stop("NA genotypes present; this script assumes complete haploid calls.")
if (any(gt < 0))     stop("Negative genotype values found.")
rownames(gt) <- NULL

if (anyDuplicated(vcf[, .(CHROM, POS)]) > 0L)
  stop("Duplicated CHROM+POS rows in the VCF: a site would be counted twice. Inspect before continuing.")

cat("Sites: ", format(nrow(vcf), big.mark = ","), "\n", sep = "")
cat("Genotype values observed (value: n calls):\n"); print(table(as.vector(gt)))

n_any_alt <- sum(rowSums(gt > 0L) > 0L)
cat("Sites where at least one isolate carries a non-reference allele: ",
    format(n_any_alt, big.mark = ","), " of ", format(nrow(vcf), big.mark = ","), "\n", sep = "")

# ------------------------------------------------------------------------------
# 2. CONTIG LENGTHS + BIN GRID
# ------------------------------------------------------------------------------
parse_contig_lengths <- function(lines) {
  if (!length(lines)) return(data.table(CHROM = character(), contig_len = integer()))
  data.table(CHROM      = sub(".*ID=([^,>]+).*", "\\1", lines),
             contig_len = suppressWarnings(as.integer(sub(".*length=([0-9]+).*", "\\1", lines))))
}
lens <- parse_contig_lengths(hdr$contig_lines)[!is.na(contig_len)]

obs     <- vcf[, .(max_pos = max(POS), n_sites = .N), by = CHROM]
contigs <- merge(obs, lens, by = "CHROM", all.x = TRUE)
contigs[, len_source := fifelse(is.na(contig_len), "max POS (no ##contig length in header)", "##contig header")]
contigs[is.na(contig_len), contig_len := max_pos]
if (any(contigs$max_pos > contigs$contig_len)) stop("A variant lies beyond its contig length; check the VCF header.")
setorder(contigs, -contig_len)

cat("\nContigs with variants:\n"); print(contigs[, .(CHROM, contig_len, n_sites, len_source)])
shown <- contigs[contig_len >= min_contig_bp]
if (nrow(shown) == 0L) stop("No contig reaches min_contig_bp (", min_contig_bp, ").")
cat("Contigs plotted (>= ", min_contig_bp, " bp): ", nrow(shown), " of ", nrow(contigs), "\n", sep = "")

grid <- contigs[, .(bin_start = seq.int(1L, contig_len, by = bin_size)), by = .(CHROM, contig_len)]
grid[, bin_end := pmin(bin_start + bin_size - 1L, contig_len)]

vcf[, bin_start := ((POS - 1L) %/% bin_size) * bin_size + 1L]

count_bins <- function(sites_dt) {
  cnt <- sites_dt[, .(n_sites = .N), by = .(CHROM, bin_start)]
  out <- merge(grid, cnt, by = c("CHROM", "bin_start"), all.x = TRUE)
  out[is.na(n_sites), n_sites := 0L]
  setorder(out, CHROM, bin_start)
  out[]
}

# ------------------------------------------------------------------------------
# 3. OPTION 1: all variant sites (all isolates)
# ------------------------------------------------------------------------------
all1 <- count_bins(vcf)
stopifnot(sum(all1$n_sites) == nrow(vcf))

# ------------------------------------------------------------------------------
# 4. OPTION 2: per group (site present if >= 1 isolate of the group has GT > 0)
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
cat("Isolates in no group: ", paste(setdiff(sample_ids, unlist(pops)), collapse = " "), "\n", sep = "")
cat("\nGroup sizes: ", paste(names(pops), lengths(pops), sep = "=", collapse = "  "), "\n", sep = "")
dup_iso <- unlist(pops)[duplicated(unlist(pops))]
if (length(dup_iso)) cat("Isolates listed in more than one group: ", paste(unique(dup_iso), collapse = " "), "\n", sep = "")

present_any <- rep(FALSE, nrow(vcf))
per_group <- rbindlist(lapply(pop_groups, function(g) {
  ids     <- pops[[g]]
  present <- rowSums(gt[, ids, drop = FALSE] > 0L) > 0L
  present_any <<- present_any | present
  out <- count_bins(vcf[present])
  stopifnot(sum(out$n_sites) == sum(present))
  out[, `:=`(group = g, n_isolates = length(ids))]
  cat(sprintf("  %-16s n=%2d  sites present: %s\n", g, length(ids), format(sum(present), big.mark = ",")))
  out
}))
cat("Sites present in no group isolate: ", format(sum(!present_any), big.mark = ","), "\n", sep = "")
per_group[, group_label := paste0(group, " (n=", n_isolates, ")")]
per_group[, group_label := factor(group_label, levels = unique(group_label))]

# ------------------------------------------------------------------------------
# 5. TABLES
# ------------------------------------------------------------------------------
tab_dir  <- file.path(out_dir, "tables_1based")
plot_dir <- file.path(out_dir, "plots")
dir.create(tab_dir,  recursive = TRUE, showWarnings = FALSE)
dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
tag <- paste0(bin_size / 1000, "kb")

fwrite(all1[, .(CHROM, bin_start, bin_end, n_sites)],
       file.path(tab_dir, paste0("variant_counts_all_isolates_", tag, "_coord_1based.tsv")), sep = "\t")
fwrite(per_group[, .(CHROM, bin_start, bin_end, group, n_isolates, n_sites)],
       file.path(tab_dir, paste0("variant_counts_per_group_", tag, "_coord_1based.tsv")), sep = "\t")
fwrite(contigs[, .(CHROM, contig_len, n_sites, len_source)],
       file.path(tab_dir, "contig_summary.tsv"), sep = "\t")

# ------------------------------------------------------------------------------
# 6. PLOTS (bars = rectangles spanning each bin; zero-count bins are drawn as nothing)
# ------------------------------------------------------------------------------
safe_name <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
bar_layer <- function() geom_rect(aes(xmin = bin_start - 1, xmax = bin_end, ymin = 0, ymax = n_sites),
                                  fill = "grey30", colour = NA)
x_mb <- scale_x_continuous(labels = function(x) x / 1e6, expand = expansion(mult = 0.005))
base_theme <- theme_bw() +
  theme(axis.text = element_text(size = 10), axis.title = element_text(size = 12),
        strip.text = element_text(size = 10), panel.grid.minor = element_blank())
cap <- paste0("Bins of ", bin_size / 1000, " kb along the reference (1527). Core-genome sites only: ",
              "an empty bin can mean no core sites, not only no variation.")

# Option 1: one panel per contig, stacked
d1 <- all1[CHROM %in% shown$CHROM]
d1[, CHROM := factor(CHROM, levels = shown$CHROM)]
p1 <- ggplot(d1) + bar_layer() +
  facet_wrap(~CHROM, ncol = 1, scales = "free_x") +
  x_mb +
  labs(x = "Position (Mb)", y = paste0("Variant sites per ", bin_size / 1000, " kb bin"),
       title = "Variant sites across the genome: all isolates", caption = cap) +
  base_theme
ggsave(file.path(plot_dir, paste0("genome_wide_variants_all_isolates_", tag, ".pdf")),
       p1, width = 12, height = 1.5 + 2.2 * nrow(shown), limitsize = FALSE)

# Option 2: one figure per contig, one row per group (shared y-axis across groups)
cap2 <- paste0(cap, "\nA site counts for a group if at least one isolate of that group carries a non-reference allele.")
for (ct in shown$CHROM) {
  d2 <- per_group[CHROM == ct]
  p2 <- ggplot(d2) + bar_layer() +
    facet_grid(group_label ~ .) +
    x_mb +
    labs(x = "Position (Mb)", y = paste0("Variant sites per ", bin_size / 1000, " kb bin"),
         title = "Variant sites across the genome: per group", subtitle = ct, caption = cap2) +
    base_theme + theme(strip.text.y = element_text(angle = 0))
  ggsave(file.path(plot_dir, paste0("genome_wide_variants_per_group_", safe_name(ct), "_", tag, ".pdf")),
         p2, width = 12, height = 1.8 + 1.8 * length(pop_groups), limitsize = FALSE)
}

# ------------------------------------------------------------------------------
# 7. MANIFEST
# ------------------------------------------------------------------------------
writeLines(c(
  paste("date:", format(Sys.time())),
  paste("vcf:", normalizePath(vcf_path), "md5:", unname(tools::md5sum(vcf_path))),
  paste("bin_size:", bin_size, " min_contig_bp:", min_contig_bp),
  paste("sites:", nrow(vcf), " samples:", length(sample_ids)),
  paste("groups:", paste(names(pops), lengths(pops), sep = "=", collapse = " ")),
  "", capture.output(sessionInfo())),
  file.path(out_dir, "manifest.txt"))

cat("\nDone. Output in: ", normalizePath(out_dir), "\n", sep = "")amo