#!/bin/bash
#SBATCH --time=1:00:00
#SBATCH --mem=16G
#SBATCH --cpus-per-task=10
#SBATCH --job-name=snippy_indi
#SBATCH --partition=pibu_el8
#SBATCH --output=/data/users/aikiror/AMR/Code/step2/logFiles/3.25_snippy_run_w_genbank/output_%J.o
#SBATCH --error=/data/users/aikiror/AMR/Code/step2/logFiles/3.25_snippy_run_w_genbank/error_%J.e
#SBATCH --mail-user=amo.ikiror@students.unibe.ch
#SBATCH --mail-type=begin,end,fail

#3.25_snippy_run_w_genbank - 1 file
#environment 
SNIPPY_ENV="snippyAMR"

#dirs
WORKDIR="/data/users/aikiror/AMR"
OUTPUTDIR="${WORKDIR}/Code/step2/output/3.25_snippy_run_w_genbank"
#snippy will make the outputdir
#mkdir -p ${OUTPUTDIR}

#input
#reference genome in fasta or genbank format
REFERENCE_FASTA="${WORKDIR}/Code/step2/output/1_minimap2_generate_fasta_index/1527_as_reference.fasta"
#sequence read file(s) in FASTA or FASTQ format; can be .gz
SEQ_READ_FILE="${WORKDIR}/Code/files/fasta_files_per_heifer/617.fasta"
#folder to put results in - see outputdir above

#genbak of reference genome:
REF_GENBANK="${WORKDIR}/Code/files/annota_output_w_gff/1527/annotation_output_1527/1527.gbk"


#kinda like running in the terminal;
#path to where my conda lives:
source /home/aikiror/miniconda3/etc/profile.d/conda.sh

#activate snippy environment
conda activate ${SNIPPY_ENV}

#run snippy
snippy --outdir ${OUTPUTDIR} \
    --ref ${REF_GENBANK} \
    --ctgs ${SEQ_READ_FILE}


# snippy --help
# SYNOPSIS
#   snippy 4.6.0 - fast bacterial variant calling from NGS reads
# USAGE
#   snippy [options] --outdir <dir> --ref <ref> --R1 <R1.fq.gz> --R2 <R2.fq.gz>
#   snippy [options] --outdir <dir> --ref <ref> --ctgs <contigs.fa>
#   snippy [options] --outdir <dir> --ref <ref> --bam <reads.bam>
# GENERAL
#   --help           This help
#   --version        Print version and exit
#   --citation       Print citation for referencing snippy
#   --check          Check dependences are installed then exit (default OFF)
#   --force          Force overwrite of existing output folder (default OFF)
#   --quiet          No screen output (default OFF)
# RESOURCES
#   --cpus N         Maximum number of CPU cores to use (default '8')
#   --ram N          Try and keep RAM under this many GB (default '8')
#   --tmpdir F       Fast temporary storage eg. local SSD (default '/tmp')
# INPUT
#   --reference F    Reference genome. Supports FASTA, GenBank, EMBL (not GFF) (default '')
#   --R1 F           Reads, paired-end R1 (left) (default '')
#   --R2 F           Reads, paired-end R2 (right) (default '')
#   --se F           Single-end reads (default '')
#   --ctgs F         Don't have reads use these contigs (default '')
#   --peil F         Reads, paired-end R1/R2 interleaved (default '')
#   --bam F          Use this BAM file instead of aligning reads (default '')
#   --targets F      Only call SNPs from this BED file (default '')
#   --subsample n.n  Subsample FASTQ to this proportion (default '1')
# OUTPUT
#   --outdir F       Output folder (default '')
#   --prefix F       Prefix for output files (default 'snps')
#   --report         Produce report with visual alignment per variant (default OFF)
#   --cleanup        Remove most files not needed for snippy-core (inc. BAMs!) (default OFF)
#   --rgid F         Use this @RG ID: in the BAM header (default '')
#   --unmapped       Keep unmapped reads in BAM and write FASTQ (default OFF)
# PARAMETERS
#   --mapqual N      Minimum read mapping quality to consider (default '60')
#   --basequal N     Minimum base quality to consider (default '13')
#   --mincov N       Minimum site depth to for calling alleles (default '10')
#   --minfrac n.n    Minumum proportion for variant evidence (0=AUTO) (default '0')
#   --minqual n.n    Minumum QUALITY in VCF column 6 (default '100')
#   --maxsoft N      Maximum soft clipping to allow (default '10')
#   --bwaopt F       Extra BWA MEM options, eg. -x pacbio (default '')
#   --fbopt F        Extra Freebayes options, eg. --theta 1E-6 --read-snp-limit 2 (default '')
# SOURCE
#   https://github.com/tseemann/snippy - Torsten Seemann