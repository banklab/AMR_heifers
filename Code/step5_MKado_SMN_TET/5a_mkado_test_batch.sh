#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=MKado
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/5a_mkado_test_batch/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/logFiles/5a_mkado_test_batch/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail


#run MKado test

#/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET/5a_mkado_test_batch.sh

set -euo pipefail

#environment 
MKADO_ENV="mkado"

#dirs
PROJDIR="/data/users/aikiror/AMR"
WORKDIR="/data/users/aikiror/AMR/Code/step5_MKado_SMN_TET"
OUTPUTDIR="${WORKDIR}/output/5a_mkado_test_batch/e_albertii_outgroup1_run"
#snippy will make the outputdir
mkdir -p ${OUTPUTDIR}

cd ${OUTPUTDIR}

#input: 5c's output is one subfolder per gene (BDFCGIOG_00227_sgbE/, etc.),
#each containing that gene's own *_combined.fasta. `mkado batch` scans the
#directory it's given directly and does NOT recurse into subfolders, so
#pointing it at 5c's parent directory finds nothing. Build a flat directory
#of symlinks to every gene's combined FASTA first, and point mkado batch at
#that instead. Symlinks (not copies) so reruns of individual 5c genes are
#picked up for free and this stays cheap.
EXTRACT_ROOT="${WORKDIR}/output/4a_extract_candidate_genes_array"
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
    echo "ERROR: no gene FASTAs found under ${EXTRACT_ROOT} — did extract candidate genes array run/succeed?" >&2
    exit 1
fi


#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate mkado environment
conda activate ${MKADO_ENV}

mkado batch \
    ${COMBINED_FASTA_FOLDER} \
    -i "ISO" \
    -o "EALB" \
    -w 0 \
    --volcano figure.pdf
