#!/bin/bash
#SBATCH --time=10:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=piawka_prep
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/4.5_bgzip_and_tabix/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/4.5_bgzip_and_tabix/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#4.5_bgzip_and_tabix
#takes vcf and replaces it with vcf.gz, and generates a .tbi
#create dirs
WORKDIR="/data/users/aikiror/AMR/Code/step2"
OUTPUTDIR="${WORKDIR}/output/4.5_bgzip_and_tabix"
mkdir -p ${OUTPUTDIR}
cd ${OUTPUTDIR}

#vcf with all the populations
VCFPATH="${WORKDIR}/output/3.85_snippy_run_generated_script"
VCF_FILE="${WORKDIR}/output/3.85_snippy_run_generated_script/core.vcf"

module load HTSlib/1.12-GCC-10.3.0

#compress 
bgzip ${VCF_FILE}

#then index
tabix -p vcf ${VCFPATH}/*.gz