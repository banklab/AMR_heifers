#!/bin/bash
#SBATCH --time=01:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=16
#SBATCH --job-name=fasta_index
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/5.15_alter_contig_names_bcftools/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/5.15_alter_contig_names_bcftools/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#5.15_alter_contig_names_bcftools

#bcftools container
CONTAINER="/containers/apptainer/bcftools:1.21--h8b25389_0"

#dirs
WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step2/output/5.15_alter_contig_names_bcftools"
OUTPUTFILE="${OUTPUTDIR}/underscore_updates_sample_name_core_vcf.gz"

VCF_FILE="${WORKDIR}/Code/step2/output/3.85_snippy_run_generated_script/core_bgzip.vcf.gz"

SAMPLE_FILE="${WORKDIR}/Code/step2/files/underscore_sample_file_vcf_renaming.txt"

mkdir -p ${OUTPUTDIR}
#change dir to outputdir
cd ${OUTPUTDIR}

#bcftools annotate
#bcftools reheader

#need to change the contig names -> seems that the / is causing piawka to think there's an empty file?
#need to change @ the contig header level
#need to change @ throughout the vcf

apptainer exec --bind /data/ ${CONTAINER} bcftools annotate \
    --rename-chrs ${SAMPLE_FILE} \
    --output ${OUTPUTFILE} \
    --output-type z \
    ${VCF_FILE}


#reheader changes sample names and header of VCF
# apptainer exec --bind /data/ ${CONTAINER} bcftools reheader \
#     --samples ${SAMPLE_FILE} \
#     --output ${OUTPUTFILE} \
#     ${VCF_FILE}
