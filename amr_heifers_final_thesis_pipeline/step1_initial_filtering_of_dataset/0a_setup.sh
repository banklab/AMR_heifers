#!/bin/bash

#run once on a login node before submitting any job in this pipeline
#one-time setup for this pipeline - run once per user, on a LOGIN node

#installs any R packages the pipeline needs that the R-bundle-CRAN module does
#not already provide, currently just eulerr (used for the euler diagram)

set -euo pipefail

module load R-bundle-CRAN/2023.11-foss-2021a
R_LIB="${HOME}/R/amr_analysis_library-foss-2021a"
mkdir -p "${R_LIB}"

R_PROFILE_USER=/dev/null R_LIBS_USER="${R_LIB}" Rscript -e '
  #eulerr 8.x needs rustc >= 1.88; the cluster has 1.60 at most.
  #pinned to the last C++-only release instead.
  install.packages(c("polyclip", "polylabelr", "GenSA", "Rcpp", "RcppArmadillo"),
                   repos = "https://cloud.r-project.org")
  install.packages("https://cloud.r-project.org/src/contrib/Archive/eulerr/eulerr_7.0.2.tar.gz",
                   repos = NULL, type = "source")
  library(eulerr); cat("eulerr", as.character(packageVersion("eulerr")), "ok\n")
'

echo "setup complete - library: ${R_LIB}"