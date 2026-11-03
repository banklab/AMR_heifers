#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=MKado_20KB
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/logFiles/4b_mkado_test_batch_from_20kb_windows/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/amr_heifers_final_thesis_pipeline/step6_MKtest/logFiles/4b_mkado_test_batch_from_20kb_windows/error_%J.e

#run MKado test on the candidate genes extracted from 20kb windows
set -euo pipefail

#environment 
MKADO_ENV="mkadoAMR"

#dirs
PROJDIR="/data/users/${USER}/AMR/amr_heifers_final_thesis_pipeline"
WORKDIR="${PROJDIR}/step6_MKtest"
OUTPUTDIR="${WORKDIR}/output/4b_mkado_test_batch_from_20kb_windows/e_albertii_outgroup1_run"
#snippy will make the outputdir
mkdir -p ${OUTPUTDIR}

cd ${OUTPUTDIR}

#input: 4a's output is one subfolder per gene (BDFCGIOG_00227_sgbE/, etc.),
#each containing that gene's own *_combined.fasta. `mkado batch` scans the
#directory it's given directly and does NOT recurse into subfolders, so
#pointing it at 5c's parent directory finds nothing. Build a flat directory
#of symlinks to every gene's combined FASTA first, and point mkado batch at
#that instead. 
EXTRACT_ROOT="${WORKDIR}/output/4a_extract_candidate_gene_MKado_from_20kb_windows"
COMBINED_FASTA_FOLDER="${OUTPUTDIR}/alignments"
 
rm -rf "${COMBINED_FASTA_FOLDER}"   # rebuild fresh each run so stale/removed genes don't linger
mkdir -p "${COMBINED_FASTA_FOLDER}"
 
n_linked=0
n_missing=0
for gene_dir in "${EXTRACT_ROOT}"/*/; do
    gene_id=$(basename "$gene_dir")
    combined="${gene_dir}${gene_id}_combined.fasta"
    if [[ -f "$combined" ]]; then
        ln -sf "$combined" "${COMBINED_FASTA_FOLDER}/${gene_id}_combined.fasta"
        n_linked=$((n_linked + 1))
    else
        echo "WARNING: no combined FASTA for ${gene_id} (expected ${combined}) — skipping" >&2
        n_missing=$((n_missing + 1))
    fi
done
 
echo "Linked ${n_linked} gene FASTA(s) into ${COMBINED_FASTA_FOLDER}; ${n_missing} gene(s) missing/skipped."
if [[ "$n_linked" -eq 0 ]]; then
    echo "ERROR: no gene FASTAs found under ${EXTRACT_ROOT} — did 5c's array run/succeed?" >&2
    exit 1
fi


#kinda like running in the terminal;
#path to where my conda lives:
CONDA_BASE="${CONDA_BASE:-$HOME/miniconda3}"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || CONDA_BASE="$HOME/miniforge3"
[[ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]] || { echo "conda.sh not found" >&2; exit 1; }
source "${CONDA_BASE}/etc/profile.d/conda.sh"

#activate mkado environment
conda activate ${MKADO_ENV}

mkado batch \
    ${COMBINED_FASTA_FOLDER} \
    -i "ISO" \
    -o "EALB" \
    -w 0 \
    --volcano figure.pdf \
    -f pretty \
    > ${OUTPUTDIR}/pretty_results.tsv

mkado batch \
    ${COMBINED_FASTA_FOLDER} \
    -i "ISO" \
    -o "EALB" \
    -w 0 \
    > ${OUTPUTDIR}/table_results.tsv