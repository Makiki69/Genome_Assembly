#!/bin/bash
#SBATCH --job-name=spades_array
#SBATCH --array=1-4
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=24:00:00
#SBATCH --qos=general
#SBATCH --output=logs/spades_%A_%a.out
#SBATCH --mail-user=rosemary.moyo@uconn.edu
#SBATCH --mail-type=ALL

module load spades

BASE_DIR=~/Genomic_Data
FASTQ_DIR=$BASE_DIR
ASSEMBLY_DIR=$BASE_DIR/assemblies

SAMPLES=("1597" "2310" "2402" "2403")

SAMPLE=${SAMPLES[$SLURM_ARRAY_TASK_ID-1]}
SAMPLE_DIR=$FASTQ_DIR/$SAMPLE

R1=$(ls $SAMPLE_DIR/*R1*.fastq.gz)
R2=$(ls $SAMPLE_DIR/*R2*.fastq.gz)

OUT_DIR=$ASSEMBLY_DIR/$SAMPLE
mkdir -p "$OUT_DIR"
rm -rf "$OUT_DIR"/*

echo "Running SPAdes for $SAMPLE"
spades.py --isolate -1 "$R1" -2 "$R2" -o "$OUT_DIR" -t 8
