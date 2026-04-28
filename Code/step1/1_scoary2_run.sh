#!/bin/bash
#SBATCH --time=2:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=2
#SBATCH --job-name=pull_scoary2
#SBATCH --output=logs/pull_scoary2_%J.out
#SBATCH --error=logs/pull_scoary2_%J.err
#SBATCH --partition=pibu_el8
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

# benefits from parallel processing 
#1 -> pull scoary2 from docker or github -> prob docker
#to acquire sif file of scoary-2
#apptainer pull docker://troder/scoary-2 -> did on 27.April.2026

#2 -> prep resistant trait.csv -> plain resistance; MDR; resistance per antibiotic -> pull from excel.

TOOLDIR="./Code/tools"
mkdir -p $"TOOLDIR"

#change dir to tooldir
cd "${TOOLDIR}"

#if tool already there, dont rerun
if [ ! -f "$TOOLDIR/scoary-2.sif" ]; then
    apptainer pull "$TOOLDIR/scoary-2.sif" docker://troder/scoary-2
fi
