# AMR in Commensal *E. coli* from Swiss Dairy Heifers — Analysis Pipeline

Phenotypic and genomic characterisation of antimicrobial resistance in commensal *Escherichia coli* from weaned dairy heifers on Swiss farms with low or absent antimicrobial use.

Amo Ikiror; amo.ikiror@students.unibe.ch; November 2nd 2026.
MSc thesis, University of Bern. 
Built on the Schmid et al. dataset (PRJNA1287220): 966 phenotyped isolates, 19 PacBio HiFi whole-genome assemblies.

The central question is **phenotype–genotype mismatch** — isolates showing a resistance phenotype without detectable resistance genes.


## Quick Start

```bash
cd /data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline

# one-time setup — run as plain bash on a LOGIN NODE, not sbatch
# (compute nodes are firewalled and cannot reach conda channels, CRAN, or registries)
bash step1_initial_filtering_of_dataset/0a_setup.sh          # R library (eulerr)
bash step2_mGWAS_w_scoary2/0a_set_up_scoary2.sh              # Apptainer container
bash step3_variant_calling_and_annotation/0a_create_snippyAMR_env.sh   # conda env
bash step6_MKtest/0a_set_up_MKado.sh                         # conda env

# everything else is submitted to SLURM, in numbered order within each step
sbatch step3_variant_calling_and_annotation/1a_generate_list_of_isolate_paths.sh
```

Scripts use `${USER}` and resolve conda/R paths at runtime, so they are not tied to one account.

> **Repository layout.** This directory is the maintained, reproducible pipeline. The sibling `../Code/` is the frozen exploratory tree — hardcoded paths, abandoned approaches, kept as a record. It is not a dependency of anything here.

---

## Tools and Environment

| | |
|---|---|
| Cluster | UBELIX (University of Bern), SLURM, partition `pibu_el8` |
| Variant calling | snippy / snippy-core / snippy-multi |
| Annotation | Bakta, snpEff, SnpSift |
| Population genetics | VCFtools (pseudo-diploid), BCFtools, HTSlib, BEDTools |
| Association | scoary2 (Apptainer container) |
| Selection tests | MKado 0.6.0 (conda env `mkadoAMR`) |
| R | `R-bundle-CRAN/2023.11-foss-2021a` + personal library `~/R/amr_analysis_library-foss-2021a` |


---

## Pipeline Structure

```
amr_heifers_final_thesis_pipeline/
├── environment_setup/                   # environment YAMLs to facilitate set up of environment
│
├── R_scripts/                           # all R, called by sbatch wrappers in the steps
│   ├── step1_prevalence_initial_filtering.R          # phenotypic prevalence, frequencies of co-resistance and co-occurence
│   ├── step2a_scoary2_resistance_files_prep.R        # generation of scoary2 trait/gene matrices (resistance)
│   ├── step2b_scoary2_methylation_files_prep.R       # generation of scoary2 trait/gene matrices ( methylation) where 0 = unmethylated; >0 methylated
│   ├── step2c_scoary2_threshold_methylation_files_prep.R  # methylation occupancy thresholds: unmethylated = less than 2 ; methylated = 2+
│   ├── step2d_scoary2_antimicrobial_class_files_prep.R    # generation of scoary2 trait/gene matrices (traits grouped by drug class)
│   ├── step4a_plot_snp_density_across_window_sizes.R # plots snp density for visualization across different window sizes
│   ├── step4b_processing_pi_fst_tajD_candidates.R    # 20 kb stats, candidate windows, processing and plotting
│   ├── step4c_processing_5kb.R                       # 5 kb zoom nested in 20 kb candidates, processing and visualization
│   ├── step5a_variant_effect_candidate_windows.R     # processes and visualizes effect categories in candidate windows
│   ├── step5b_plotVariantEffectDistribution.R        # processes and visualizes genome-wide effect distribution
│   ├── plot_number_and_type_of_variants_at_diff_levels.R  # plots the distribution of the different variant-types
│   └── filterMKadoResults.R                          # MK test output filtering
│
├── step1_initial_filtering_of_dataset/  # phenotype dataset (n=966)
│   ├── 0a_setup.sh                      # install R packages into the personal library
│   └── 1a_run_initial_filtering_R.sh    # prevalence, co-resistance, seasonal turnover
│
├── step2_mGWAS_w_scoary2/               # pan-mGWAS gene–trait association
│   ├── 0a_set_up_scoary2.sh             # pull scoary-2_latest.sif (login node)
│   ├── 1a_scoary_resistance_trait_files_prep.sh   # build trait & gene matrices
│   ├── 1b_CARD_count_of_genes.sh        # ARG counts per isolate from ABRicate/CARD
│   └── 2a_scoary2_run.sh                # scoary2 with phylogenetic correction
│
├── step3_variant_calling_and_annotation/   # assemblies -> annotated core VCF
│   ├── 0a_create_snippyAMR_env.sh       # conda env from environment.yml (login node)
│   ├── 1a_generate_list_of_isolate_paths.sh  # isolate -> assembly FASTA paths
│   ├── 1b_generate_snippy_sample_list.sh     # snippy-multi sample table
│   ├── 2a_snippy_multi_run_genbank.sh   # core SNP calling vs the 1527 GenBank reference
│   ├── 3a_snpEff.sh                     # annotate core.vcf (snippy-bundled database)
│   ├── 3b_snpSift.sh                    # extract ANN fields 
│   └── 3c_vcfEffOnePerLine.sh           # one annotation per row -> 
│
├── step4_VCFtools_analysis/             # population genomics scan
│   ├── 1a_convert_haploid_to_diploid.sh # recode haploid genotype to homozygous pseudo-diploid
│   ├── 1b_snp_density.sh                # SNP density calculated for 5, 10, 15, 20, 25, 30, 40, 50 kb windows
│   ├── 1c_visualize_snp_density_R.sh    # visualize snp density (window-size choice)
│   ├── 1d_separate_vcf_by_pop.sh        # split VCF by resistance group (.pop files)
│   ├── 1e_generate_clean_gff_1527.sh    # strip the ##FASTA block from the Bakta GFF3
│   ├── 2a_calc_fst.sh                   # windowed Weir–Cockerham FST, 6 comparisons
│   ├── 2b_calc_pi.sh                    # windowed nucleotide diversity, per group
│   ├── 2c_calc_tajD.sh                  # windowed Tajima's D, per group
│   ├── 2d_plot_fst_pi_tajD_R.sh         # genome-wide plots + candidate window calling
│   ├── 2e_compare_card_and_candidate_regions.sh      # ARGs within candidate windows
│   ├── 3a_bedtools_intersect_candidate_windows.sh    # genes & CARD hits per comparison (20kb window)
│   ├── 3b_filter_gff_hits_w_locus_tag_and_gene_names.sh   # parse locus tag and gene attributes of genes in 20kb candidate windows
│   ├── 4a_processing_5kb_R.sh           # 5 kb zoom nested inside 20 kb candidates
│   ├── 4b_bedtools_intersect_5kb_subset.sh           # genes in the surviving 5 kb bins
│   ├── 4c_filter_gff_hits_w_locus_tag_and_gene_names_5kb_subset.sh  # genes and locus tags, 5 kb subset
│   ├── 5a_sort_and_tabix_gff.sh         # sorted, bgzipped, indexed GFF for region queries
│   ├── logFiles/
│   ├── metadata_VCF_list/               # <group>.pop files define the resistance groups
│   └── output/
│
├── step5_process_annotation_output/     # variant effects
│   ├── 1a_filter_snpEff_variant_effect_R.sh      # effects in candidate windows vs background
│   └── 1b_plot_variant_effect_distribution_R.sh  # genome-wide effect distribution
│
├── step6_MKtest/                        # McDonald–Kreitman / selection tests
│   ├── 0a_set_up_MKado.sh               # conda env 'mkadoAMR' (login node)
│   ├── 1a_snippy_multi_run_on_isolates_w_fasta.sh  # all isolates vs 1527 FASTA
│   ├── 1b_snippy_run_on_outgroups.sh    # outgroup call (E. albertii) vs the same reference
│   ├── 2a_decompose_multi_allelic_sites.sh         # split multi-allelic records
│   ├── 3a_extract_candidate_gene_MKado_array_top5KB_candidates.sh  # array: genes from 5 kb subset
│   ├── 3b_mkado_test_batch_top5KB_candidates.sh    # MK runs on those genes
│   ├── 4a_extract_candidate_gene_MKado_from_20kb_windows.sh        # genes from 20 kb candidates
│   └── 4b_mkado_test_batch_from_20kb_windows.sh    # MK runs on those genes
│
├── files/                               # static reference inputs
│   ├── annotation_output_w_gff/         # Bakta annotation of reference 1527 (.gbk, .gff, .faa, .fna, etc)
│   ├── annot_of_all_genes_per_heifer_using_Bakta_from_abricate/  # ABRicate CARD per isolate
│   └── fasta_per_heifer/                # PacBio HiFi assemblies, one per isolate
│
├── input/                               # phenotype data and metadata
│   └── e_albertii_ASM1690475v2/         # outgroup genome for the MK test
│   └── Querverweis.csv/                 #phenotypic data on all isolates sampled by Schmid et all
│   └── zum_rechnen.csv/                #phenotypic data on isolates that were sequenced 
│
├── tools/                               # containers and third-party binaries
└── README.md
```

Each step directory also holds `output/<substep>/` and `logFiles/<substep>/`, created by the scripts.

---

## Pipeline Workflow

### Step 1: Phenotype Dataset (`step1_initial_filtering_of_dataset/`)

**Purpose:** establish phenotypic resistance prevalence and co-resistance patterns across the full 966-isolate dataset.

Reads the phenotypic resistance table (`Querverweis.csv`), computes prevalence by farm and season (Frühling/Herbst), and characterises co-resistance combinations. The streptomycin–tetracycline phenotype identified here motivates the genomic work in later steps.

`0a_setup.sh` installs R packages the `R-bundle-CRAN` module does not provide — currently just `eulerr`, pinned to 7.0.2.

### Step 2: Pan-GWAS with scoary2 (`step2_mGWAS_w_scoary2/`)

**Purpose:** test gene–trait association across the pan-genome, with phylogenetic correction.

Builds trait and gene presence/absence matrices from Roary output and ABRicate/CARD calls, then runs scoary2 with permutation testing and pairwise correction. Separate preparation scripts handle resistance traits, drug-class groupings, and Dam methylation traits.

> **note.** The scoary2 and methylation pipelines are operational but did not make it into the thesis write-up. They are retained here as complete, runnable analyses.

### Step 3: Variant Calling and Annotation (`step3_variant_calling_and_annotation/`)

**Purpose:** turn 19 assemblies into an annotated core VCF.

Isolate **1527** — pan-susceptible, Farm A is the internal reference. All coordinates are therefore 1527 coordinates. The **GenBank** form is used here because that is what gives snippy a pre-built snpEff database.

 snpEff output:  one variant can carry several annotations — so `3c` splits each annotation onto its own row to produce a rectangular table for R.

> **Structural limitation.** Reference-based calling is blind to accessory content. Plasmids and the ARGs central to this thesis (`strA` aka `APH(3'')-Ib`, `strB` aka `APH(6)-Id`,`sul2`, `tetB`, `TEM-1`, `floR`) are absent from 1527 and cannot appear in `core.vcf`. They are recovered separately via ABRicate/CARD and Roary.

### Step 4: Population Genomics Scan (`step4_VCFtools_analysis/`)

**Purpose:** locate core-genome regions of elevated differentiation and reduced diversity between resistance groups, and annotate the genes in them.

**Groups** are defined by `.pop` files in `metadata_VCF_list/strains_gene_sus_list/`:

| Group | n | Note |
|---|---|---|
| `SMN_TET_wARG` | 10 | 6 of 10 are ST718 |
| `SMN_TET_no_ARG` | 5 | spans ST7083, ST10, ST325-ST- |
| `AMP_CHL_SMN` | 2 | Farm B clonal pair (1026/1336), ST677 |
| `susceptible` | 2 | includes reference 1527, and 1341|

**Flow:** pseudo-diploid recoding (`1a`) -> window-size snp-density evaluation (`1b`–`1c`) -> per-group VCFs (`1d`) -> clean GFF (`1e`) -> FST/π/Tajima's D at 20 kb (`2a`–`2c`) -> candidate windows (`2d`) -> annotation and ARG intersection (`2e`, `3a`–`3b`) -> 5 kb zoom nested inside the candidates (`4a`–`4c`) -> sorted/indexed GFF for region queries (`5a`).

Two candidate-window strategies are produced: `95thperc_Fst_5thperc_pi` (combined, the stricter sweep-shaped signature) and `only_95thperc_Fst` (differentiation alone). Thresholds are **per comparison**, not genome-wide, to preserve cross-comparison interpretability.

### Step 5: Variant Effects (`step5_process_annotation_output/`)

**Purpose:** describe the functional character of variants inside candidate windows against a genome-wide background for the same isolates.

One effect per site (most severe annotation: HIGH > MODERATE > LOW > MODIFIER). Multi-allelic sites are scored only on the ALT alleles the relevant isolates actually carry. Descriptive only.


### Step 6: McDonald–Kreitman Test (`step6_MKtest/`)

**Purpose:** targeted test for selection on candidate genes, using a genuine outgroup.

In-group isolates (`1a`) and the *E. albertii* outgroup (`1b`) are called separately against the same 1527 FASTA reference, so both share one coordinate system. In-group isolates and 1527 itself cannot serve as an outgroup — hence the external genome in `input/e_albertii_ASM1690475v2/`.

Multi-allelic sites are decomposed (`2a`) before MKado runs. Candidate genes are then extracted and tested from two sources: the 5 kb subset (`3a`–`3b`) and the 20 kb candidate windows (`4a`–`4b`). Both extraction scripts are SLURM array jobs indexed into a locus-tag list, looking up coordinates from `1527_clean.gff` per task.

---

## Input Files

| File | Description | Format |
|---|---|---|
| `files/fasta_per_heifer/*.fasta` | PacBio HiFi assemblies, one per isolate (n=19) | FASTA |
| `files/annotation_output_w_gff/annotation_output_1527/1527.gbk` | Reference 1527, Bakta annotation | GenBank |
| `files/annotation_output_w_gff/.../1527.gff` | Reference 1527, gene annotations | GFF3 |
| `files/annot_of_all_genes_per_heifer_.../1527_card.tsv` | ABRicate CARD screen of 1527 | TSV, 1-based |
| `input/Querverweis.csv` | Phenotypic resistance, 966 isolates | CSV |
| `step4_.../metadata_VCF_list/strains_gene_sus_list/*.pop` | Isolate membership per group | one ID per line |

## Data Availability

Source dataset: NCBI BioProject **PRJNA1287220** (Schmid et al.).

---

*Ikiror — UniBe*