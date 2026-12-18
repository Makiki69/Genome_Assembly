#!/bin/bash
#SBATCH --job-name=nanopore_qc
#SBATCH --array=1-4
#SBATCH --cpus-per-task=8
#SBATCH --mem=64G
#SBATCH --time=24:00:00
#SBATCH --qos=general
#SBATCH --output=logs/nanopore_qc_%A_%a.out

set -euo pipefail

module load NanoPlot
module load quast
module load busco
module load minimap2
module load samtools

BASE_DIR="$HOME/Genomic_Data"
ASSEMBLY_DIR="$BASE_DIR/assemblies"
QC_DIR="$BASE_DIR/assembly_QC"

SAMPLES=("1279" "4793" "9357" "14064")

SAMPLE=${SAMPLES[$((SLURM_ARRAY_TASK_ID-1))]}

READ_DIR="$BASE_DIR/$SAMPLE"
ASSEMBLY="$ASSEMBLY_DIR/$SAMPLE/assembly.fasta"
OUT_DIR="$QC_DIR/$SAMPLE"

mkdir -p "$OUT_DIR"

# Locate Nanopore reads
mapfile -t READS < <(
    find "$READ_DIR" -maxdepth 1 -type f \
        -name "*.fastq.gz" \
        ! -name "*R1*" \
        ! -name "*R2*" | sort
)

if [ "${#READS[@]}" -ne 1 ]; then
    echo "ERROR: Expected one Nanopore FASTQ for $SAMPLE."
    echo "Found ${#READS[@]} files."
    exit 1
fi

READS_FILE="${READS[0]}"

if [ ! -s "$ASSEMBLY" ]; then
    echo "ERROR: Missing assembly: $ASSEMBLY"
    exit 1
fi

echo "Starting QC for $SAMPLE"


# 1. Raw Nanopore read QC

mkdir -p "$OUT_DIR/NanoPlot"

NanoPlot \
    --fastq "$READS_FILE" \
    --outdir "$OUT_DIR/NanoPlot" \
    --threads 8 \
    --plots hex dot

# 2. Assembly statistics

mkdir -p "$OUT_DIR/QUAST"

quast.py \
    "$ASSEMBLY" \
    -o "$OUT_DIR/QUAST" \
    -t 8

# 3. BUSCO genome completeness

mkdir -p "$OUT_DIR/BUSCO"

busco \
    -i "$ASSEMBLY" \
    -o "busco_${SAMPLE}" \
    -m genome \
    -l bacteria_odb10 \
    -c 8 \
    --out_path "$OUT_DIR/BUSCO"

# 4. Map Nanopore reads to assembly

mkdir -p "$OUT_DIR/Coverage"

minimap2 \
    -ax map-ont \
    -t 8 \
    "$ASSEMBLY" \
    "$READS_FILE" \
    | samtools sort \
        -@ 8 \
        -o "$OUT_DIR/Coverage/aligned.bam" -

samtools index \
    "$OUT_DIR/Coverage/aligned.bam"

# Alignment statistics
samtools flagstat \
    "$OUT_DIR/Coverage/aligned.bam" \
    > "$OUT_DIR/Coverage/flagstat.txt"

# Per-base coverage
samtools depth -aa \
    "$OUT_DIR/Coverage/aligned.bam" \
    > "$OUT_DIR/Coverage/depth.txt"

# Coverage summary
samtools coverage \
    "$OUT_DIR/Coverage/aligned.bam" \
    > "$OUT_DIR/Coverage/coverage_summary.txt"

echo "QC completed for $SAMPLE"
