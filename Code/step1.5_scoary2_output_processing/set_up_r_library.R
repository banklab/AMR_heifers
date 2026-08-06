lib <- "~/R/library"

#install packages required in later steps
install.packages(
  c("forcats", "ape", "patchwork", "scales"),
  lib     = lib,
  repos   = "https://cloud.r-project.org"
)

if (!require("BiocManager", lib.loc = lib))
  install.packages("BiocManager", lib = lib, repos = "https://cloud.r-project.org")

BiocManager::install("ggtree", lib = lib)

#check
.libPaths()          # should show ~/R/library first
library(forcats)     # should load without error
library(ape)
library(patchwork)
library(ggtree)