# ==============================================================================
# variant_effect_distribution.R
#
# snpEff-paper-style bar chart: number of variant SITES per predicted effect
# category, (1) for all isolates, (2) for each group (.pop file).
#
# Counting rules (stated so the numbers can be interpreted):
#  * One effect per site. The VCF has several ANN entries per site (one per
#    allele x feature), so each site is assigned its MOST SEVERE effect
#    (snpEff impact HIGH > MODERATE > LOW > MODIFIER; ties broken by `effect_priority`).
#    Bars therefore sum to the number of sites. This is NOT the same as
#    snpEff's own summary, which counts every annotation.
#  * Multi-allelic sites: only annotations for ALT alleles actually carried by the
#    isolates of the set being plotted are eligible (GT 1 = first ALT, 2 = second ...).
#  * A site belongs to a group if >= 1 isolate of the group carries a non-reference
#    allele (GT > 0). Compound terms (a&b) are reduced to the first term.
#  * NS/Syn = missense_variant sites / synonymous_variant sites (site-level,
#    one effect per site; not a codon-level dN/dS).
# ==============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
})

args <- commandArgs(trailingOnly = TRUE)

vcf_path          <- args[1] # plain-text snpEff-annotated haploid VCF
pop_dir           <- args[2] # folder holding the .pop files
out_dir           <- args[3]

#group names are taken from the .pop filenames, so adding or renaming a group
#needs no edit here - e.g. SMN_TET_no_ARG.pop -> "SMN_TET_no_ARG"
pop_groups <- sort(sub("\\.pop$", "", list.files(pop_dir, pattern = "\\.pop$")))
if (length(pop_groups) == 0L) stop("No .pop files found in ", pop_dir)
cat("Groups found: ", paste(pop_groups, collapse = ", "), "\n", sep = "")

per_group_free_y <- FALSE   # TRUE: each group panel gets its own y-scale

# tie-break order within the same impact class (most severe first); unknown terms go last
effect_priority <- c("stop_gained", "start_lost", "stop_lost", "frameshift_variant",
                     "splice_acceptor_variant", "splice_donor_variant", "missense_variant",
                     "initiator_codon_variant", "stop_retained_variant", "splice_region_variant",
                     "synonymous_variant", "start_retained_variant", "5_prime_UTR_variant",
                     "3_prime_UTR_variant", "non_coding_transcript_exon_variant",
                     "upstream_gene_variant", "downstream_gene_variant", "intergenic_region")
impact_levels <- c("HIGH", "MODERATE", "LOW", "MODIFIER")

# ------------------------------------------------------------------------------
# 1. READ VCF: CHROM, POS, ALT, INFO, genotypes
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

# ------------------------------------------------------------------------------
# 2. PARSE ANN (one row per annotation) AND ALT ALLELES (one row per ALT)
# ------------------------------------------------------------------------------
has_ann <- grepl("(^|;)ANN=", vcf$INFO)
cat("Sites with an ANN field: ", format(sum(has_ann), big.mark = ","), " of ", format(n_sites, big.mark = ","), "\n", sep = "")
idx   <- which(has_ann)
ann   <- sub("^(.*;)?ANN=([^;]*).*$", "\\2", vcf$INFO[idx])
parts <- strsplit(ann, ",", fixed = TRUE)
annot <- data.table(site = rep(idx, lengths(parts)), raw = unlist(parts, use.names = FALSE))
annot[, c("allele", "effect", "impact") := tstrsplit(raw, "|", fixed = TRUE, keep = 1:3)]
annot[, raw := NULL]
cat("Annotations: ", format(nrow(annot), big.mark = ","), " (", round(nrow(annot) / length(idx), 2), " per annotated site)\n", sep = "")

n_compound <- annot[grepl("&", effect, fixed = TRUE), .N]
annot[, effect := sub("&.*$", "", effect)]
cat("Annotations with compound effect terms reduced to first term: ", format(n_compound, big.mark = ","), "\n", sep = "")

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
cat("ALT alleles: ", nrow(alt_long), " over ", n_sites, " sites; max ALT per site: ", max(alt_long$k), "\n", sep = "")
cat("Max genotype value in VCF: ", max(gt), "\n", sep = "")
if (max(gt) > max(alt_long$k)) stop("A genotype refers to an ALT index that does not exist.")

setkey(annot, site, allele)

# ------------------------------------------------------------------------------
# 3. ONE EFFECT PER SITE FOR A SET OF ISOLATES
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
  if (length(unmatched)) {
    best <- rbind(best, data.table(site = unmatched, effect = "no_matching_annotation", impact = NA_character_))
  }
  best <- best[site %in% present_sites]
  stopifnot(nrow(best) == length(present_sites), !anyDuplicated(best$site))
  list(best = best, n_present = length(present_sites), n_unmatched = length(unmatched))
}

# ------------------------------------------------------------------------------
# 4. GROUPS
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
cat("Group sizes: ", paste(names(pops), lengths(pops), sep = "=", collapse = "  "), "\n", sep = "")

sets <- c(list(all_isolates = sample_ids), pops)
res  <- lapply(sets, classify_set)
for (s in names(res))
  cat(sprintf("  %-16s isolates=%2d  sites=%s  no matching annotation=%d\n", s, length(sets[[s]]),
              format(res[[s]]$n_present, big.mark = ","), res[[s]]$n_unmatched))

counts <- rbindlist(lapply(names(res), function(s) {
  tb <- res[[s]]$best[, .(n_sites = .N), by = effect]
  tb[, `:=`(set = s, n_isolates = length(sets[[s]]), set_total = res[[s]]$n_present)]
}))
effect_order <- counts[set == "all_isolates"][order(-n_sites), effect]
effect_order <- c(effect_order, setdiff(unique(counts$effect), effect_order))
full <- CJ(set = names(sets), effect = effect_order)
full <- merge(full, counts, by = c("set", "effect"), all.x = TRUE)
full[is.na(n_sites), n_sites := 0L]
full[, `:=`(n_isolates = length(sets[[set[1]]]), set_total = res[[set[1]]]$n_present), by = set]
full[, pct_of_set_sites := round(100 * n_sites / set_total, 2)]
full[, effect := factor(effect, levels = effect_order)]
setorder(full, set, effect)

ns_syn <- full[, .(ns_syn = {
  s <- n_sites[effect == "synonymous_variant"]; m <- n_sites[effect == "missense_variant"]
  if (length(s) == 0L || s == 0L) NA_real_ else m / s }), by = set]
full <- merge(full, ns_syn, by = "set")
setorder(full, set, effect)

# ------------------------------------------------------------------------------
# 5. TABLES
# ------------------------------------------------------------------------------
tab_dir  <- file.path(out_dir, "tables")
plot_dir <- file.path(out_dir, "plots")
dir.create(tab_dir,  recursive = TRUE, showWarnings = FALSE)
dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)

fwrite(full[set == "all_isolates", .(effect, n_sites, pct_of_set_sites, set_total, ns_syn)],
       file.path(tab_dir, "variant_effect_counts_all_isolates.tsv"), sep = "\t")
fwrite(full[set != "all_isolates", .(group = set, n_isolates, effect, n_sites, pct_of_set_sites, set_total, ns_syn)],
       file.path(tab_dir, "variant_effect_counts_per_group.tsv"), sep = "\t")
# per-site audit table (1-based POS), all isolates
audit <- merge(res$all_isolates$best, vcf[, .(site = seq_len(.N), CHROM, POS, ALT)], by = "site")
setorder(audit, CHROM, POS)
fwrite(audit[, .(CHROM, POS, ALT, effect, impact)],
       file.path(tab_dir, "site_effect_all_isolates_coord_1based.tsv"), sep = "\t")

# ------------------------------------------------------------------------------
# 6. PLOTS
# ------------------------------------------------------------------------------
set_label <- function(s) {
  d <- full[set == s][1]
  nm <- if (s == "all_isolates") "All isolates" else s
  paste0(nm, " (n=", d$n_isolates, " isolates)\n", format(d$set_total, big.mark = ","), " variant sites; ",
         "NS/Syn = ", ifelse(is.na(d$ns_syn), "NA", sprintf("%.2f", d$ns_syn)))
}
full[, panel := factor(vapply(set, set_label, character(1)),
                       levels = vapply(names(sets), set_label, character(1)))]

effect_plot <- function(d) {
  ggplot(d, aes(effect, n_sites)) +
    geom_col(fill = "grey35", width = 0.7) +
    geom_text(aes(label = scales::comma(n_sites)), vjust = -0.4, size = 3) +
    scale_y_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.12))) +
    labs(x = NULL, y = "Variant sites") +
    theme_bw() +
    theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 10),
          panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
          strip.text = element_text(size = 10))
}
cap <- "One effect per site (most severe annotation). NS/Syn = missense / synonymous sites."

p_all <- effect_plot(full[set == "all_isolates"]) + facet_wrap(~panel) +
  labs(title = "Variant effects: whole genome (all isolates)", caption = cap)
ggsave(file.path(plot_dir, "variant_effects_all_isolates.pdf"), p_all, width = 9, height = 6.5)

# --- per-group: one panel, bars dodged by group -------------------------------
grp_cols <- c(
  "SMN_TET_wARG"   = "darkorange",
  "SMN_TET_no_ARG" = "steelblue",
  "AMP_CHL_SMN"    = "firebrick",
  "susceptible"    = "darkgreen"
)

d_grp <- copy(full[set != "all_isolates"])
d_grp[, grp := factor(set, levels = pop_groups)]

grp_display <- c(
  "SMN_TET_wARG"   = "SMN-TET with ARGs",
  "SMN_TET_no_ARG" = "SMN-TET without ARGs",
  "AMP_CHL_SMN"    = "AMP-CHL-SMN",
  "susceptible"    = "Pan-susceptible"
)

grp_lab <- function(s) {
  d  <- d_grp[set == s][1]
  nm <- ifelse(is.na(grp_display[s]), s, unname(grp_display[s]))
}

grp_labels <- vapply(pop_groups, grp_lab, character(1))

p_grp <- ggplot(d_grp, aes(effect, n_sites, fill = grp)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  geom_text(aes(label = scales::comma(n_sites)),
            position = position_dodge(width = 0.8),
            hjust = -0.15, size = 4.0) +
  scale_x_discrete(limits = rev(levels(d_grp$effect))) +
  scale_fill_manual(values = grp_cols,
                    labels = grp_labels,
                    breaks = pop_groups,
                    name   = NULL,
                    guide  = guide_legend(reverse = TRUE)) +
  scale_y_continuous(labels = scales::comma,
                     expand = expansion(mult = c(0, 0.15))) +
  coord_flip() +
  labs(x = NULL, y = "Variant sites",
       title = "Variant effects per group",
       #subtitle = "A site counts for a group if at least one of its isolates carries a non-reference allele.",
       caption = cap) +
  theme_bw(base_size = 14) +
  theme(axis.text.y = element_text(size = 12),
        panel.grid.minor = element_blank(),
        panel.grid.major.y = element_blank(),
        legend.position = "top")

ggsave(file.path(plot_dir, "variant_effects_per_group.pdf"), p_grp, width = 14, height = 9)

# ------------------------------------------------------------------------------
# 7. MANIFEST
# ------------------------------------------------------------------------------
writeLines(c(
  paste("date:", format(Sys.time())),
  paste("vcf:", normalizePath(vcf_path), "md5:", unname(tools::md5sum(vcf_path))),
  paste("sites:", n_sites, " isolates:", length(sample_ids)),
  paste("groups:", paste(names(pops), lengths(pops), sep = "=", collapse = " ")),
  "", capture.output(sessionInfo())),
  file.path(out_dir, "manifest.txt"))
cat("\nDone. Output in: ", normalizePath(out_dir), "\n", sep = "")