library(readr)
library(dplyr)
setwd("/Users/amoriki/Desktop/Code/MSc/Thesis/Code")

res <- read_tsv("./fromVSCode/step4_MKtest/output_18834579.txt")

#p < 0.05, significant
nominal_hits <- res %>%
  filter(p_value < 0.05) %>%   
  arrange(p_value)

#p < 0.05, NI less than 1 = excess divergence, suggesting positive selection; points to the right
nominal_hits_pos_selection <- res %>%
  filter(p_value < 0.05, NI < 1) %>%   
  arrange(p_value)


#p < 0.05, NI more than 1 = excess polymorphism, suggesting segregating weakly deleterious variants; points to the left
nominal_hits_weak_deleterious <- res %>%
  filter(p_value < 0.05, NI > 1) %>%  
  arrange(p_value)


nominal_hits
nominal_hits_pos_selection
nominal_hits_weak_deleterious

#add dn/ds
res <- res %>%
  mutate(
    dN = Dn / Ln,          # nonsynonymous divergence rate
    dS = Ds / Ls,          # synonymous divergence rate
    dN_dS = dN / dS        # = (Dn/Ln) / (Ds/Ls), the site-normalized ratio
  )

#add pn/ps
res <- res %>%
  mutate(
    pN = Pn / Ln,
    pS = Ps / Ls,
    pN_pS = pN / pS        # = (Pn/Ln) / (Ps/Ls)
  )

high_dNdS_nominal_hits <- res %>%
  filter(p_value < 0.05, is.finite(dN_dS)) %>%
  arrange(p_value)

high_dNdS_nominal_hits

#alt with only smn-tet (w and no ARG) vs outgroup
smn_tet_res <- read_tsv("./fromVSCode/step4_MKtest/smn_tet_isolates.txt", skip=1, col_names=TRUE)

#p < 0.05, significant
nominal_hits_smn_tet <- smn_tet_res %>%
  filter(p_value < 0.05) %>%   
  arrange(p_value)

#p < 0.05, NI less than 1 = excess divergence, suggesting positive selection; points to the right
nominal_hits_pos_selection_smn_tet <- smn_tet_res %>%
  filter(p_value < 0.05, NI < 1) %>%   
  arrange(p_value)


#p < 0.05, NI more than 1 = excess polymorphism, suggesting segregating weakly deleterious variants; points to the left
nominal_hits_weak_deleterious_smn_tet <- smn_tet_res %>%
  filter(p_value < 0.05, NI > 1) %>%  
  arrange(p_value)


nominal_hits_smn_tet
nominal_hits_pos_selection_smn_tet
nominal_hits_weak_deleterious_smn_tet

#add dn/ds
smn_tet_res <- smn_tet_res %>%
  mutate(
    dN = Dn / Ln,          # nonsynonymous divergence rate
    dS = Ds / Ls,          # synonymous divergence rate
    dN_dS = dN / dS        # = (Dn/Ln) / (Ds/Ls), the site-normalized ratio
  )

#add pn/ps
smn_tet_res <- smn_tet_res %>%
  mutate(
    pN = Pn / Ln,
    pS = Ps / Ls,
    pN_pS = pN / pS        # = (Pn/Ln) / (Ps/Ls)
  )

high_dNdS_nominal_hits_smn_tet <- smn_tet_res %>%
  filter(p_value < 0.05, is.finite(dN_dS)) %>%
  arrange(p_value)

high_dNdS_nominal_hits_smn_tet

positive_NI <-
  
