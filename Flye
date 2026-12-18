#!/bin/bash
#SBATCH --job-name=flye_array
#SBATCH --array=1-4
#SBATCH --cpus-per-task=8
#SBATCH --mem=64G
#SBATCH --time=24:00:00
#SBATCH --qos=general
#SBATCH --output=logs/flye_%A_%a.out

module load flye

BASE_DIR=~/Genomic_Data
FASTQ_DIR=$BASE_DIR
ASSEMBLY_DIR=$BASE_DIR/assemblies

#Nanopore samples only
SAMPLES=("1279" "4793" "9357" "14064")

SAMPLE=${SAMPLES[$SLURM_ARRAY_TASK_ID-1]}
SAMPLE_DIR=$FASTQ_DIR/$SAMPLE

SE=$(ls $SAMPLE_DIR/*.fastq.gz | grep -v "R1" | grep -v "R2")

OUT_DIR=$ASSEMBLY_DIR/$SAMPLE
mkdir -p "$OUT_DIR"
rm -rf "$OUT_DIR"/*

echo "Running Flye for $SAMPLE"
flye --nano-raw "$SE" --out-dir "$OUT_DIR" --threads 8
