#!/usr/bin/env Rscript

#filters the dataset, prevalence analysis, turnover plots, and resistance combination counts

#load library
library(tidyverse)
if (!requireNamespace("eulerr", quietly = TRUE)) {
  stop("eulerr not found - run setup.sh on a login node first")
}
library(eulerr)

#get arguments from .sh script
args <- commandArgs(trailingOnly = TRUE)

#stop early with a readable error instead of dir.create(NA) further down
if (length(args) < 2) {
  stop("usage: Rscript 01_prevalence_initial_filtering.R <output_dir> <dataset.csv>")
}

#output directories
output_dir   <- args[1]
turnover_dir <- file.path(output_dir, "turnover_plots")

#creates output directories
dir.create(output_dir,   showWarnings = FALSE, recursive = TRUE)
dir.create(turnover_dir, showWarnings = FALSE, recursive = TRUE)

message("output dir: ", output_dir)
message("R version: ", R.version.string)

#load dataset
message("loading dataset from: ", args[2])
amr_cows_df_file <- args[2]
if (!file.exists(amr_cows_df_file)) stop("dataset not found: ", amr_cows_df_file)

#fileEncoding pinned: column names and season labels contain umlauts, and the
#grepl() filters below silently match nothing if the encoding is wrong
amr_cows_df <- read.csv(amr_cows_df_file, fileEncoding = "UTF-8")
message("rows read: ", nrow(amr_cows_df), " | columns: ", ncol(amr_cows_df))

#filter out extra columns
amr_cows_df <- amr_cows_df %>% select(1:Average_age_autumn)
message("columns kept: ", ncol(amr_cows_df))

#fail here rather than producing empty tables later
required_cols <- c("Zur.Resistenztestung.senden", "Resultat_Resi", "Tiername",
                   "Beprobungszeitpunkt", "Farm_ID", "Resi_count", "Multidrug",
                   "Projektnummern", "AMO", "TIG")
missing_cols <- setdiff(required_cols, names(amr_cows_df))
if (length(missing_cols) > 0) stop("missing columns: ", paste(missing_cols, collapse = ", "))

####PREVALENCE ANALYSIS
#965
#filters for animals that were sent for testing (Zur.Resistenztestung.senden = ja)
sent_for_testing <- amr_cows_df %>%
  filter(grepl("ja", Zur.Resistenztestung.senden, ignore.case = TRUE))
message("isolates sent for testing: ", nrow(sent_for_testing))

#954
#filters for animals that were successfully sent for testing (Resultat.Resi = ja)
successfully_sent_for_testing <- sent_for_testing %>%
  filter(grepl("ja", Resultat_Resi, ignore.case = TRUE))
message("of those, successfully sent for testing: ", nrow(successfully_sent_for_testing))

#animals with a successfully tested isolate at BOTH timepoints (spring, fall)
paired_ids <- successfully_sent_for_testing %>%
  group_by(Tiername) %>%
  summarise(n_seasons = n_distinct(Beprobungszeitpunkt), .groups = "drop") %>%
  filter(n_seasons == 2) %>%
  pull(Tiername)
message("animals with isolates at both timepoints: ", length(paired_ids))

#880
#filters for animals that have isolates at both timepoints
paired_isolates <- successfully_sent_for_testing %>%
  filter(Tiername %in% paired_ids)
message("isolates from those animals: ", nrow(paired_isolates))
message("farms represented: ", length(unique(paired_isolates$Farm_ID)))

#how many isolates are left after filtering
nrow(paired_isolates)
#number of isolates across the sampling timepoint
message("number of isolates across the sampling timepoint: ")
print(count(paired_isolates, Beprobungszeitpunkt))

#isolates per animal, expect all at n = 2
message("isolates per animal: ")
print(paired_isolates %>% count(Tiername) %>% count(n, name = "n_animals"))


#440 <- only looking at the spring isolates
spring_filtered_tested_successful_present_in_both <- paired_isolates %>%
  filter(
    (grepl("ja", Anwesend.Frühling, ignore.case = TRUE)),
    (grepl("Frühling", Beprobungszeitpunkt, ignore.case = TRUE)))

#440 <- only looking at the fall isolates
herbst_filtered_tested_successful_present_in_both <- paired_isolates %>%
  filter(
    (grepl("ja", Anwesend.Herbst, ignore.case = TRUE)),
    (grepl("Herbst", Beprobungszeitpunkt, ignore.case = TRUE)))

message("spring isolates: ", nrow(spring_filtered_tested_successful_present_in_both),
        " | fall isolates: ", nrow(herbst_filtered_tested_successful_present_in_both))


#split a season's isolates into a named list, one element per farm.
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

#split by season
fruhling_farm_list <- split_by_farm(paired_isolates, "Frühling")
herbst_farm_list   <- split_by_farm(paired_isolates, "Herbst")
message("farms in spring list: ", length(fruhling_farm_list),
        " | fall list: ", length(herbst_farm_list))

#a farm in one list but not the other makes plot_resistance_changes() fail on NULL
if (!setequal(names(fruhling_farm_list), names(herbst_farm_list))) {
  warning("farm sets differ between seasons")
}

##indicator columns (0/1 per isolate)
# Resi_count = number of drugs the isolate is resistant to
# Multidrug  = MDR count 1=MDR; 0=not MDR
paired_isolates$Susceptible              <- ifelse(paired_isolates$Resi_count == 0, 1, 0)
paired_isolates$Resistant                <- ifelse(paired_isolates$Resi_count >  0, 1, 0)
paired_isolates$Resistant.to.more.than.1 <- ifelse(paired_isolates$Resi_count >  1, 1, 0)
paired_isolates$MDR                      <- ifelse(paired_isolates$Multidrug  >  0, 1, 0)

# sanity: every isolate is either susceptible or resistant, never both/neither
stopifnot(all(paired_isolates$Susceptible + paired_isolates$Resistant == 1))
stopifnot(!any(is.na(paired_isolates$Resi_count)), !any(is.na(paired_isolates$Multidrug)))
message("sanity checks passed")

#denominators per season
n_spring <- sum(grepl("Frühling", paired_isolates$Beprobungszeitpunkt, ignore.case = TRUE))
n_autumn <- sum(grepl("Herbst",   paired_isolates$Beprobungszeitpunkt, ignore.case = TRUE))
n_total  <- nrow(paired_isolates)
message("denominators - spring: ", n_spring, " | autumn: ", n_autumn, " | total: ", n_total)

stopifnot(n_spring + n_autumn == n_total) 

#isolates exhibiting resistance (res = yes) -> count of paired_isolates$Resistant
#isolates exhibiting resistance to more than 1 drug (res > 1) count of paired_isolates$Resistant.to.more.than.1
#isolates exhibiting resistance MDR (MDR = yes) count of paired_isolates$MDR

#helper: one row of the table + its Fisher test
# builds the 2x2 as season (rows) x outcome (cols) via table()
make_row <- function(outcome_col, label) {
  tab <- table(
    season  = factor(ifelse(grepl("Frühling", paired_isolates$Beprobungszeitpunkt,
                                  ignore.case = TRUE), "Spring", "Autumn"),
                     levels = c("Spring", "Autumn")),
    outcome = factor(paired_isolates[[outcome_col]], levels = c(0, 1))
  )
  
  spring_n <- tab["Spring", "1"]
  autumn_n <- tab["Autumn", "1"]
  total_n  <- spring_n + autumn_n
  p        <- fisher.test(tab)$p.value

  message("  ", outcome_col, ": spring=", spring_n, " autumn=", autumn_n,
          " total=", total_n, " p=", signif(p, 3))
  
  data.frame(
    Measure = label,
    Spring  = sprintf("%d (%.1f%%)", spring_n, 100 * spring_n / n_spring),
    Autumn  = sprintf("%d (%.1f%%)", autumn_n, 100 * autumn_n / n_autumn),
    P.value = ifelse(p < 0.001, "<0.001", sprintf("%.3f", p)),
    Total   = sprintf("%d (%.1f%%)", total_n, 100 * total_n / n_total),
    stringsAsFactors = FALSE
  )
}

#assemble 
message("building prevalence table")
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

#save as tsv so the table isn't only in the logfile
write.table(results_table,
            file = file.path(output_dir, "prevalence_table.tsv"),
            sep = "\t", row.names = FALSE, col.names = TRUE, quote = FALSE)
message("wrote prevalence_table.tsv")

####TURNOVER
message("building turnover plots")

plot_resistance_changes <- function(farm_id) {
  #pull same farm from both season lists
  farm_fruhling <- fruhling_farm_list[[farm_id]] %>% mutate(season = "Frühling")
  farm_herbst   <- herbst_farm_list[[farm_id]]   %>% mutate(season = "Herbst")
  
  #combine keeping only animals present in BOTH seasons
  shared_animals <- intersect(farm_fruhling$Tiername, farm_herbst$Tiername)

  message("  farm ", farm_id, ": spring heifers (including the susceptibles)=", nrow(farm_fruhling),
          " fall heifers (including the susceptibles)=", nrow(farm_herbst), " shared animals=", length(shared_animals))
  
  combined <- bind_rows(farm_fruhling, farm_herbst) %>%
    filter(Tiername %in% shared_animals) %>%   # only animals in both timepoints
    pivot_longer(
      cols = AMO:TIG,
      names_to = "antibiotic",
      values_to = "result"
    )
  
  #identify changes per animal-antibiotic combination
  #"I" matches none of these branches, so it falls through to NA
  changes <- combined %>%
    select(Tiername, antibiotic, result, season) %>%
    pivot_wider(names_from = season, values_from = result) %>%
    mutate(
      changed = case_when(
        Frühling == "R" & Herbst != "R" ~ "loss",       #resistant in spring, not resistant in fall
        Frühling != "R" & Herbst == "R" ~ "gain",        #not resistant in spring, resistant in fall
        Frühling == "R" & Herbst == "R" ~ "persistence",    #resistant in both spring and fall
        Frühling == "S" & Herbst == "S"~ "susceptible"                                #not resistant in either #not printing this
      )
    )

  #tallies in the log so the numbers behind each png are recoverable
  message("changes per animal x antimicrobial")
  tally <- changes %>% filter(changed %in% c("loss", "gain", "persistence")) %>% count(changed)
  if (nrow(tally) > 0) {
    message("    ", paste(tally$changed, tally$n, sep = "=", collapse = " "))
  }
  
  #join change info back onto combined long data
  combined <- combined %>%
    left_join(changes %>% select(Tiername, antibiotic, changed),
              by = c("Tiername", "antibiotic"))
  
  #plot
  ggplot(combined %>% filter(result == "R" | changed %in% c("loss", "gain")),
         aes(x = as.character(Tiername), y = antibiotic, fill = changed)) +
    geom_tile(color = "white", linewidth = 0.5) +
    scale_fill_manual(values = c(
      "persistence"  = "tomato",     # resistant in both — red
      "gain"      = "orange",     #new resistance — orange
      "loss"     = "steelblue",  #lost resistance — blue
      "susceptible" = "grey90"      #not resistant — grey
    )) +
    labs(
      title = paste("Isolate Resistance Changes per Heifer: Spring vs Fall — Farm", farm_id),
      x = "Animal ID",
      y = "Antibiotic",
      fill = "Change"
    ) +
    theme_minimal(base_size=14) +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
}

# get all unique farm IDs across both lists
all_farm_ids <- unique(paired_isolates$Farm_ID)

# generate all plots
plot_list <- map(all_farm_ids, plot_resistance_changes) %>%
  setNames(all_farm_ids)

#plot all  - use if you dont want to save the plots just yet
#walk(plot_list, print)

#save each turnover plot as its own png, named by farm
iwalk(plot_list, function(p, farm_id) {
  ggsave(
    filename = file.path(turnover_dir,
                         paste0("turnover_farm_", gsub("[^A-Za-z0-9_-]", "_", farm_id), ".png")),
    plot = p, width = 12, height = 7, dpi = 300
  )
})
message("wrote ", length(plot_list), " turnover plots to ", turnover_dir)


#### antibiotic combination
message("counting resistance combinations")

#AMO:TIG selects the drug block by column order, not by name
isolates_and_antibiotics <- paired_isolates %>%
  select(Projektnummern, AMO:TIG)

isolates_and_antibiotics <- isolates_and_antibiotics %>%
  mutate(across(AMO:TIG, ~ case_when(
    . == "S" ~ 0,
    . == "R" ~ 1,
    TRUE ~ NA_real_  # anything else (e.g. "I") becomes NA
  )))
message("drug columns: ", ncol(isolates_and_antibiotics) - 1,
        " | R cells: ", sum(isolates_and_antibiotics %>% select(AMO:TIG) == 1, na.rm = TRUE),
        " | NA cells: ", sum(is.na(isolates_and_antibiotics %>% select(AMO:TIG))))

combos <- isolates_and_antibiotics %>%
  rowwise() %>%
  mutate(
    # collapse all antibiotic names where value == 1 into a single string
    combo = paste(
      names(across(AMO:TIG))[which(c(across(AMO:TIG)) == 1)],
      collapse = " + "
    )
  ) %>%
  ungroup()

# replace empty string with "susceptible" for isolates with no resistance
combos <- combos %>%
  mutate(combo = ifelse(combo == "", "susceptible", combo))
message("susceptible: ", sum(combos$combo == "susceptible"),
        " | resistant to >=1: ", sum(combos$combo != "susceptible"))

#count how often each unique combo appears, with % of all isolates
combo_counts <- combos %>%
  group_by(combo) %>%
  summarise(n_isolates = n(), .groups = "drop") %>%
  mutate(percent = round(100 * n_isolates / nrow(combos), 1)) %>%
  arrange(desc(n_isolates))
message("distinct combinations: ", nrow(combo_counts))

#append a totals row; percentages are summed AFTER rounding so the
#column adds up to what is printed (may land on 99.9 or 100.1)
combo_counts <- combo_counts %>%
  bind_rows(data.frame(
    combo      = "Total",
    n_isolates = sum(combo_counts$n_isolates),
    percent    = ceiling(sum(combo_counts$percent)) #ceiling to 100
  ))

combo_counts

#save as tsv with headers
write.table(combo_counts,
            file = file.path(output_dir, "combo_counts.tsv"),
            sep = "\t", row.names = FALSE, col.names = TRUE, quote = FALSE)
message("wrote combo_counts.tsv")

comboZ <- combos %>% mutate(isolate_id = row_number())

# Build named lists of isolate IDs per drug
# filter(== 1) drops NA, so intermediates are excluded from the sets
smn_ids <- comboZ %>% filter(SMN == 1) %>% pull(Projektnummern)
tet_ids <- comboZ %>% filter(TET == 1) %>% pull(Projektnummern)
amp_ids <- comboZ %>% filter(AMP == 1) %>% pull(Projektnummern)
chl_ids <- comboZ %>% filter(CHL == 1) %>% pull(Projektnummern)  #not used in the diagram
venn_list <- list(
  SMN = smn_ids,
  TET = tet_ids,
  AMP = amp_ids
)
message("SMN: ", length(smn_ids), " | TET: ", length(tet_ids),
        " | AMP: ", length(amp_ids), " | CHL: ", length(chl_ids))

###proportional venn diagram##

fit <- euler(venn_list, shape = "circle")

#euler fits areas numerically, check these before using the figure
message("euler fit - stress: ", signif(fit$stress, 3),
        " | diagError: ", signif(fit$diagError, 3))


#export the proportional euler diagram as pdf
pdf(file.path(output_dir, "euler_SMN_TET_AMP.pdf"), width = 7, height = 7)
plot(fit,
     quantities = list(type = c("counts", "percent"), cex = 1.0),
     fills = list(fill = c("#0A2F57", "#2E86C1", "#AED6F1"), alpha = 0.75),
     edges = list(col = "black", lwd = 1.5),
     labels = list(cex = 1.3))
dev.off()
message("wrote euler_SMN_TET_AMP.pdf")

message("done - outputs in ", output_dir)