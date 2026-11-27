Amo Ikiror; amo.ikiror@students.unibe.ch; November 2nd 2026.
MSc thesis, University of Bern. Phenotypic and genomic characterisation of
antimicrobial resistance in commensal *E. coli* from weaned dairy heifers on
Swiss farms with low or absent antimicrobial use.


Built on the Schmid et al. dataset (NCBI BioProject PRJNA1287220):
966 phenotyped isolates, 19 PacBio HiFi assemblies.

## Two directories

**`amr_heifers_final_thesis_pipeline/`** — the reproducible pipeline behind the
thesis. Start here. It has its own README with setup instructions, step
descriptions and the standing caveats.

`Code/` is where the analysis was developed between <01/04/2026-29/10/2026>. It contains
approaches that were tried and abandoned (piawka, VEP), not mentioned in the write up (Scoary2), intermediate layouts, and scripts that depend on
directory structures that no longer exist. It is retained because the
reasoning behind several methodological choices only exists there, and
because the thesis cites results that were first produced in it.

Nothing in `Code/` is a dependency of the pipeline. =

## Running it

Everything runs on UBELIX (SLURM). See
`amr_heifers_final_thesis_pipeline/README.md`.

## Not in the repository

Pipeline outputs, logs, and large data files (VCFs, BAMs, assemblies) are
gitignored. The pipeline regenerates them; the source data is at PRJNA1287220.
---
*Ikiror — UniBe*