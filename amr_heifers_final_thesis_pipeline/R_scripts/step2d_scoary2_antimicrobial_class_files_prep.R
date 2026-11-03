#may 10th 2026

#library needed
library(tidyverse)

#import arguments from slurm script
args <- commandArgs(trailingOnly = TRUE)

#file paths
traits_path <- args[1] #traits -> individual antibiotic traits csv
output_dir  <- args[2] 
antibio_class_path <- args[3]


message("Loading data files...")
#antibiotic to class mapping; load
abx_class <- read_csv(antibio_class_path, show_col_types = FALSE) %>%
  rename(antibiotic = Abbreviation,
         class      = `Class of Antibiotic`) %>%
  mutate(class = str_replace_all(class, " ", "_"))

#load traits
traits <- read_csv(traits_path, show_col_types = FALSE) %>%
  rename(isolate = Projektnummern)

#1. class-level binary resistance (0/1)
# for each class: resistant=1 if resistant to ANY antibiotic in that class
class_binary <- traits %>%
  pivot_longer(-isolate, names_to = "antibiotic", values_to = "resistant") %>%
  left_join(abx_class, by = "antibiotic") %>%
  group_by(isolate, class) %>%
  summarise(resistant = as.integer(any(resistant == 1)), .groups = "drop") %>%
  pivot_wider(names_from = class, values_from = resistant) %>%
  # put isolate column first with original name
  rename(Projektnummern = isolate)

write_csv(class_binary,
          file.path(output_dir, "traits_by_class_binary.csv"))
message("Written: traits_by_class_binary.csv")
print(class_binary)

# ── 2. class-level counts (how many antibiotics in class are resistant) ───────
class_counts <- traits %>%
  pivot_longer(-isolate, names_to = "antibiotic", values_to = "resistant") %>%
  left_join(abx_class, by = "antibiotic") %>%
  group_by(isolate, class) %>%
  summarise(n_resistant = sum(resistant), .groups = "drop") %>%
  pivot_wider(names_from = class, values_from = n_resistant) %>%
  rename(Projektnummern = isolate)

write_csv(class_counts,
          file.path(output_dir, "traits_by_class_counts.csv"))
message("Written: traits_by_class_counts.csv")
print(class_counts)

#3. trait-info file
# format: Trait | Description (tab-separated)
# Description lists which antibiotics belong to that class
trait_info <- abx_class %>%
  group_by(class) %>%
  summarise(
    antibiotics = paste(antibiotic, collapse = ", "),
    .groups = "drop"
  ) %>%
  transmute(
    Trait       = class,
    Description = paste0("Resistance to ", class,
                         " antibiotics (", antibiotics, ")")
  )

write_tsv(trait_info,
          file.path(output_dir, "antimicrobial_class_trait_info.tsv"))
message("Written: antimicrobial_class_trait_info.tsv")
print(trait_info)