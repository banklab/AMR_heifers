#april 28th 2026

args <- commandArgs(trailingOnly = TRUE)
##############################################
# FILE PATHS
##############################################
message("Loading data files...")
working_dir_path <- args[1] 
zum_rechnen_path <- args[2] 

#set working dir
setwd(working_dir_path)
#import csv as data frame
amr_cows_df <- read.csv(zum_rechnen_path)

library(dplyr)
library(tidyr)
library(ggplot2)

nrow(amr_cows_df)  # count = 19

#filter for specific data

#traits_individual_antibiotics
#new data frame with projektnummern and antibiotics
isolates_and_antibiotics <- amr_cows_df %>%
  select(Projektnummern, AMO:TIG)

#S->0, R-> 1, I-> NA
isolates_and_antibiotics <- isolates_and_antibiotics %>%
  mutate(across(AMO:TIG, ~ case_when(
    . == "S" ~ 0,
    . == "R" ~ 1,
    TRUE ~ NA_real_  # anything else (e.g. "I") becomes NA
  )))

write.table(isolates_and_antibiotics, file="traits_individual_antibiotics.csv", row.names=FALSE, sep=",")

#new data frame with projektnummern and resistance phenotype
isolates_and_resistance_phenotype <- amr_cows_df %>%
  select(Projektnummern, resultat_resi)

#nein->0, ja-> 1, k/a-> NA
isolates_and_resistance_phenotype <- isolates_and_resistance_phenotype %>%
  mutate(across(resultat_resi, ~ case_when(
    . == "nein" ~ 0,
    . == "ja" ~ 1,
    TRUE ~ NA_real_  # anything else (e.g. "k/a") becomes NA
  )))
write.table(isolates_and_resistance_phenotype, file="traits_resistance.csv", row.names=FALSE,sep=",")

#new data frame with projektnummern and multi drug resistance (3+) <- strict definition
isolates_and_mdr_phenotype <- amr_cows_df %>%
  select(Projektnummern, Multidrug)

write.table(isolates_and_mdr_phenotype,file="traits_multidrug_resistance.csv", row.names=FALSE, sep=",")

#new data frame with projektnummern and more than 1 drug resistance (1+) <-my def:)
isolates_and_more_than_1drug_resistance_phenotype <- amr_cows_df %>%
  select(Projektnummern, Resi_count)

#1drug->0, 2+-> 1, 0-> NA
isolates_and_more_than_1drug_resistance_phenotype <- isolates_and_more_than_1drug_resistance_phenotype %>%
  mutate(across(Resi_count, ~ case_when(
    . == "1" ~ 0,
    . >= "2" ~ 1,
    TRUE ~ NA_real_  # anything else (e.g. "0") becomes NA
  )))

write.table(isolates_and_more_than_1drug_resistance_phenotype,file="traits_more_than_1drug_resistance.csv", row.names=FALSE, sep=",")
