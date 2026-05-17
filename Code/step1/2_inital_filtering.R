#april 21st 2026

args <- commandArgs(trailingOnly = TRUE)
##############################################
# FILE PATHS
##############################################
message("Loading data files...")
# 0-fold data
working_dir_path <- args[1] 
amr_cows_df_path <- args[2]

#####

#set working dir
setwd(working_dir_path)
#import csv as data frame
amr_cows_df <- read.csv(amr_cows_df_path)


head(amr_cows_df) #exploring the first few rows + columns
str(amr_cows_df) #column types
colnames(amr_cows_df) #column names
summary(amr_cows_df) #basic stats on the columns 

amr_cows_df$Tiername <- as.character(amr_cows_df$Tiername) #disable sceintific notation 

head(amr_cows_df$Tiername)
barplot(table(amr_cows_df$Tiername))

library(tidyverse)

#filter for: sent for resistance testing, present in spring and fall
df_filtered <- amr_cows_df %>%
  filter(
    grepl("ja", Zur.Resistenztestung.senden, ignore.case = TRUE),
    grepl("ja", Anwesend.Frühling, ignore.case = TRUE),
    grepl("ja", Anwesend.Herbst, ignore.case = TRUE)
  )

nrow(df_filtered)  # count = 902

#filter for present in spring/Fruhling -> 452 & sent for resistance testing, present in spring and fall
fruhling_df_filtered <- df_filtered %>%
  filter( X. == "Frühling")

#filter for present in fall/herbst -> 450 & sent for resistance testing, present in spring and fall
herbst_df_filtered <- df_filtered %>%
  filter( X. == "Herbst")

#split by farm
farm_list <- df_filtered %>% 
  group_by(Farm_ID) %>% 
  group_split() %>% #split dataframes into individual dataframes - one per farm
  setNames(unique(df_filtered$Farm_ID)) #name each dataframe by farm name

#filter by farm: plot ->
#tiername (categorical) by antibiotic (categorical)
#tiername by combinations of antibiotic resistance where = R


pos_in_spring_and_fall_filter <- farm_list %>% 
  filter(
    grepl("Frühling", X., ignore.case = TRUE),
    pos.in.spring.and.fall >=1)
####

# Summary table from it
summary_table <- base_filtered %>%
  group_by(Farm_ID) %>%
  summarise(
    count_pos_in_spring_and_fall    = sum(pos.in.spring.and.fall >= 1, na.rm = TRUE),
    count_AB_AF = sum(grepl("ja", pos.in.spring.neg.in.fall, ignore.case = TRUE) & col_AF >= 1, na.rm = TRUE),
    count_AG    = sum(col_AG >= 1, na.rm = TRUE),
    count_AH    = sum(col_AH >= 1, na.rm = TRUE),
    total       = n()
  )


pos_in_spring_neg_in
pos.in.spring.neg.in.fall >= 1


# One numeric variable per animal — good starting point
ggplot(df_filtered, aes(x = Tiername, y = some_numeric_column)) +
  geom_point() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))  # rotates labels if crowded
 # If you want to explore multiple numeric columns at once, pivot to long format


amr_cows_df_long <- amr_cows_df %>%
  pivot_longer(cols = -Tiername,   # everything except animal_name
               names_to = "variable",
               values_to = "value")

# Then facet by variable — one panel per column
ggplot(amr_cows_df_long, aes(x = Tiername, y = value)) +
  geom_point() +
  facet_wrap(~ variable, scales = "free_y") +  # free_y lets each panel have its own y scale
  theme(axis.text.x = element_text(angle = 45, hjust = 1))





####
# pull one farm out to test
one_farm <- herbst_farm_list[["10A"]]  # replace Farm1 with an actual farm ID

# ── Plot 1: Tiername by each antibiotic (resistant or not) ──────────────────

# first pivot to long format so each row is one animal-antibiotic combination
one_farm_long <- one_farm %>%
  pivot_longer(
    cols = AMO:TIG,  # replace with your actual antibiotic column names
    names_to = "antibiotic",
    values_to = "result"
  ) %>%
  filter(result == "R")  # keep only resistant results

ggplot(one_farm_long, aes(x = Tiername, y = antibiotic)) +
  geom_tile(fill = "tomato", color = "white") +  # heatmap style - good for categorical x categorical
  labs(
    title = "Herbst: Resistant isolates by animal and antibiotic",
    subtitle = paste("Farm:", one_farm$Farm_ID[1]),
    x = "Animal ID",
    y = "Antibiotic"
  ) +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
####



####
library(dplyr)
library(tidyr)
library(ggplot2)

####
#take 2 split by farm
split_by_farm <- function(df, season_pattern) {
  df %>%
    filter(grepl(season_pattern, X., ignore.case = TRUE)) %>%
    group_by(Farm_ID) %>%
    group_split() %>%
    setNames(
      df %>%
        filter(grepl(season_pattern, X., ignore.case = TRUE)) %>%
        pull(Farm_ID) %>%
        unique() %>%
        sort()
    )
}

#split by season
fruhling_farm_list <- split_by_farm(df_filtered, "Frühling")
herbst_farm_list   <- split_by_farm(df_filtered, "Herbst")


#Test individual
farm_fruhling <- fruhling_farm_list[["10A"]] %>% mutate(season = "Frühling")
farm_herbst   <- herbst_farm_list[["10A"]]   %>% mutate(season = "Herbst")

#combine, keeping only animals present in BOTH seasons
shared_animals <- intersect(farm_fruhling$Tiername, farm_herbst$Tiername)

combined <- bind_rows(farm_fruhling, farm_herbst) %>%
  filter(Tiername %in% shared_animals) %>%   # only animals in both timepoints
  pivot_longer(
    cols = AMO:TIG,
    names_to = "antibiotic",
    values_to = "result"
  )

#identify changes per animal-antibiotic combination
changes <- combined %>%
  select(Tiername, antibiotic, result, season) %>%
  pivot_wider(names_from = season, values_from = result) %>%
  mutate(
    changed = case_when(
      Frühling == "R" & Herbst != "R" ~ "loss",       # was resistant, now not
      Frühling != "R" & Herbst == "R" ~ "gain",        # newly resistant
      Frühling == "R" & Herbst == "R" ~ "persistence",    # resistant in both
      TRUE ~ "susceptible"                                # not resistant in either # not printing this
    )
  )

# join change info back onto combined long data
combined <- combined %>%
  left_join(changes %>% select(Tiername, antibiotic, changed),
            by = c("Tiername", "antibiotic"))

# plot
ggplot(combined %>% filter(result == "R" | changed %in% c("loss", "gain")),
       aes(x = as.character(Tiername), y = antibiotic, fill = changed)) +
  geom_tile(color = "white", linewidth = 0.5) +
  scale_fill_manual(values = c(
    "persistence"  = "tomato",     # resistant in both — red
    "gain"      = "orange",     # new resistance — orange
    "loss"     = "steelblue",  # lost resistance — blue
    "susceptible" = "grey90"      # not resistant — grey
  )) +
  labs(
    title = paste("Resistance changes: Frühling vs Herbst — Farm 10A"),
    x = "Animal ID",
    y = "Antibiotic",
    fill = "Change"
  ) +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

#function of above
plot_resistance_changes <- function(farm_id) {
  # pull same farm from both season lists
  farm_fruhling <- fruhling_farm_list[[farm_id]] %>% mutate(season = "Frühling")
  farm_herbst   <- herbst_farm_list[[farm_id]]   %>% mutate(season = "Herbst")
  
  # combine, keeping only animals present in BOTH seasons
  shared_animals <- intersect(farm_fruhling$Tiername, farm_herbst$Tiername)
  
  combined <- bind_rows(farm_fruhling, farm_herbst) %>%
    filter(Tiername %in% shared_animals) %>%   # only animals in both timepoints
    pivot_longer(
      cols = AMO:TIG,
      names_to = "antibiotic",
      values_to = "result"
    )
  
  #identify changes per animal-antibiotic combination
  changes <- combined %>%
    select(Tiername, antibiotic, result, season) %>%
    pivot_wider(names_from = season, values_from = result) %>%
    mutate(
      changed = case_when(
        Frühling == "R" & Herbst != "R" ~ "loss",       # was resistant, now not
        Frühling != "R" & Herbst == "R" ~ "gain",        # newly resistant
        Frühling == "R" & Herbst == "R" ~ "persistence",    # resistant in both
        TRUE ~ "susceptible"                                # not resistant in either
      )
    )
  
  # join change info back onto combined long data
  combined <- combined %>%
    left_join(changes %>% select(Tiername, antibiotic, changed),
              by = c("Tiername", "antibiotic"))
  
  #plot
  ggplot(combined %>% filter(result == "R" | changed %in% c("loss", "gain")),
         aes(x = as.character(Tiername), y = antibiotic, fill = changed)) +
    geom_tile(color = "white", linewidth = 0.5) +
    scale_fill_manual(values = c(
      "persistence"  = "tomato",     # resistant in both — red
      "gain"      = "orange",     # new resistance — orange
      "loss"     = "steelblue",  # lost resistance — blue
      "susceptible" = "grey90"      # not resistant — grey
    )) +
    labs(
      title = paste("Resistance changes: Frühling vs Herbst — Farm", farm_id),
      x = "Animal ID",
      y = "Antibiotic",
      fill = "Change"
    ) +
    theme_minimal() +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
}

# get all unique farm IDs across both lists
all_farm_ids <- unique(df_filtered$Farm_ID)

# generate all plots
plot_list <- map(all_farm_ids, plot_resistance_changes) %>%
  setNames(all_farm_ids)

#plot all 
walk(plot_list, print)

plot_resistance_changes("7C")
