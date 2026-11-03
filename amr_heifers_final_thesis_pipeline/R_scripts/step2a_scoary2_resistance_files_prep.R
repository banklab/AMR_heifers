#april 28th 2026
#builds the scoary2 trait tables from the phenotype sheet
#usage: Rscript traits_tables.R <output_dir> <data_from_sequenced_isolates.csv>

library(dplyr)
library(tidyr)
library(ggplot2)

args <- commandArgs(trailingOnly = TRUE)

if (length(args) < 2) stop("usage: Rscript traits_tables.R <output_dir> <data_from_sequenced_isolates.csv>")

##############################################
# FILE PATHS
##############################################
message("Loading data files...")
working_dir_path <- args[1] 
data_from_sequenced_isolates_path <- args[2] 

if (!file.exists(data_from_sequenced_isolates_path)) stop("dataset not found: ", data_from_sequenced_isolates_path)
dir.create(working_dir_path, showWarnings = FALSE, recursive = TRUE)

#set working dir - output files are written here
setwd(working_dir_path)
message("output dir: ", working_dir_path)

#import csv as data frame
amr_cows_df <- read.csv(data_from_sequenced_isolates_path)

nrow(amr_cows_df)  # count = 19
message("isolates loaded: ", nrow(amr_cows_df))

#fail here rather than writing an empty trait table
required_cols <- c("Projektnummern", "Multidrug", "Resi_count", "AMO", "TIG")
missing_cols <- setdiff(required_cols, names(amr_cows_df))
if (length(missing_cols) > 0) stop("missing columns: ", paste(missing_cols, collapse = ", "))

#writes a trait table and reports its 0/1/NA counts
#scoary2 reads 0 = trait absent, 1 = trait present, NA = unknown
save_traits <- function(df, file) {
  trait <- df[[2]]
  message(file, " - 0: ", sum(trait == 0, na.rm = TRUE),
          " | 1: ", sum(trait == 1, na.rm = TRUE),
          " | NA: ", sum(is.na(trait)),
          " | isolates: ", nrow(df))
  write.table(df, file = file, row.names = FALSE, sep = ",")
}

#filter for specific data

#traits_individual_antibiotics
#new data frame with projektnummern and antibiotics
#AMO:TIG picks the drug block by column order, not by name
isolates_and_antibiotics <- amr_cows_df %>%
  select(Projektnummern, AMO:TIG)

#S->0, R-> 1, I-> NA
isolates_and_antibiotics <- isolates_and_antibiotics %>%
  mutate(across(AMO:TIG, ~ case_when(
    . == "S" ~ 0,
    . == "R" ~ 1,
    TRUE ~ NA_real_  # anything else (e.g. "I") becomes NA
  )))

message("traits_individual_antibiotics.csv - drugs: ", ncol(isolates_and_antibiotics) - 1,
        " | R cells: ", sum(isolates_and_antibiotics %>% select(AMO:TIG) == 1, na.rm = TRUE),
        " | NA cells: ", sum(is.na(isolates_and_antibiotics %>% select(AMO:TIG))))
write.table(isolates_and_antibiotics, file="traits_individual_antibiotics.csv", row.names=FALSE, sep=",")

#the three phenotype traits below use the same logic as the prevalence script:
#Resi_count > 0 = resistant, Resi_count > 1 = resistant to more than 1 drug,
#Multidrug > 0 = MDR. as.numeric() so these are numeric, not string, comparisons

#new data frame with projektnummern and resistance phenotype
#Resi_count = number of drugs the isolate is resistant to
isolates_and_resistance_phenotype <- amr_cows_df %>%
  select(Projektnummern, Resi_count) %>%
  mutate(Resistant = ifelse(as.numeric(Resi_count) > 0, 1, 0)) %>%
  select(Projektnummern, Resistant)

save_traits(isolates_and_resistance_phenotype, "traits_resistance.csv")

#new data frame with projektnummern and multi drug resistance (3+) <- strict definition
isolates_and_mdr_phenotype <- amr_cows_df %>%
  select(Projektnummern, Multidrug) %>%
  mutate(MDR = ifelse(as.numeric(Multidrug) > 0, 1, 0)) %>%
  select(Projektnummern, MDR)

save_traits(isolates_and_mdr_phenotype, "traits_multidrug_resistance.csv")

#new data frame with projektnummern and more than 1 drug resistance (1+) <-my def:)
#pan-susceptible isolates are 0 here, not NA, to match the prevalence script
isolates_and_more_than_1drug_resistance_phenotype <- amr_cows_df %>%
  select(Projektnummern, Resi_count) %>%
  mutate(Resistant.to.more.than.1 = ifelse(as.numeric(Resi_count) > 1, 1, 0)) %>%
  select(Projektnummern, Resistant.to.more.than.1)

save_traits(isolates_and_more_than_1drug_resistance_phenotype, "traits_more_than_1drug_resistance.csv")

message("done - 4 trait tables written to ", working_dir_path)