# *Leptospira* Genome Assembly and Quality Control

This repository documents de novo assembly of eight *Leptospira* isolate datasets on the UConn Mantis HPC cluster: **four paired-end Illumina samples assembled with SPAdes** and **four Oxford Nanopore samples assembled with Flye**. It also describes quality-control checks required before assemblies are released for species identification, annotation, orthology inference, or phylogenetics.

> The assembly commands and SLURM requests below are based on the scripts supplied for this project. QC procedures are a proposed follow-up workflow; **no QC result or assembly completeness claim is implied**.

## Samples and assembly inputs

| Platform | Samples | Raw reads | Assembler | Expected assembly FASTA |
|---|---|---|---|---|
| Illumina | 1597, 2310, 2402, 2403 | Paired `*R1*.fastq.gz`, `*R2*.fastq.gz` | SPAdes `--isolate` | `contigs.fasta` |
| Nanopore | 1279, 4793, 9357, 14064 | Nanopore `*.fastq.gz` (excluding R1/R2) | Flye `--nano-raw` | `assembly.fasta` |

Inputs are expected under `~/Genomic_Data/<sample>/`. Assembly outputs are under `~/Genomic_Data/assemblies/<sample>/`.

## Software

- **SPAdes:** de novo assembly of Illumina isolate reads.
- **Flye:** long-read assembly of Nanopore data.
- **FastQC / NanoPlot:** sequencing read quality.
- **QUAST:** contig counts, total length, N50, GC content and related assembly metrics.
- **BUSCO:** conserved single-copy gene recovery (not proof of a closed genome).
- **BWA-MEM / minimap2:** align reads back to Illumina / Nanopore assemblies respectively.
- **SAMtools:** mapping statistics, coverage breadth and depth.
- **Optional:** Kraken2 for taxonomic screening; CheckM2 for complementary completeness/contamination estimates; reference-aware comparison against a suitable *Leptospira* genome.

Software versions and database releases should be recorded from the actual environment. The supplied assembly scripts use HPC `module load spades` and `module load flye`; no exact assembler versions were provided.

## SLURM resources requested

| Assembly job | Array | CPUs per task | RAM per task | Time per task | QOS |
|---|---|---:|---:|---:|---|
| SPAdes Illumina | `1-4` | 8 | 32 GB | 24 h | `general` |
| Flye Nanopore | `1-4` | 8 | 64 GB | 24 h | `general` |
| Proposed Illumina QC | `1-4` | 8 | 32 GB | 24 h | `general` |
| Proposed Nanopore QC | `1-4` | 8 | 64 GB | 24 h | `general` |

These are **requested allocations, not observed peaks**. Four array tasks can run concurrently subject to scheduler limits, so aggregate resource demand may be higher. Check actual usage with:

```bash
sacct -j JOB_ID --format=JobID,JobName,Elapsed,AllocCPUS,ReqMem,MaxRSS,State
```

## 1. Illumina assembly: SPAdes

The original script uses:

```bash
module load spades
spades.py --isolate -1 "$R1" -2 "$R2" -o "$OUT_DIR" -t 8
```

For each sample, `R1` and `R2` are selected from the sample's compressed paired-end FASTQ files. SPAdes writes `contigs.fasta` and other assembly outputs into the sample directory.

**Pre-run checks:** verify exactly one correctly paired R1/R2 dataset is selected (or explicitly handle multiple lanes), inspect read quality/adapters, and ensure sufficient disk space. If reads require trimming, document the tool and settings and assemble the trimmed pair consistently.

## 2. Nanopore assembly: Flye

The original script uses:

```bash
module load flye
flye --nano-raw "$SE" --out-dir "$OUT_DIR" --threads 8
```

Flye writes `assembly.fasta` and an `assembly_info.txt` file. Inspect the latter for contig length, coverage, and circularity indications. Use an input mode appropriate to the actual basecalling quality and Flye version; `--nano-raw` reflects the original run, not necessarily the best setting for newer high-quality reads.

Nanopore-only assemblies can contain residual indel errors that affect coding sequences. Evaluate whether polishing with a model matched to the sequencing chemistry/basecaller is necessary before annotation.

## Important rerun safety

Both original scripts contain:

```bash
rm -rf "$OUT_DIR"/*
```

**Remove this destructive line before reusing the scripts.** It erases previous assembly outputs. Instead, create a new versioned run directory, and preserve original outputs and logs. Create `logs/` before submitting if the script uses `--output=logs/...`:

```bash
mkdir -p logs
sbatch spades_array.sh
sbatch flye_array.sh
```

Replace script filenames above with their actual names in this repository.

## 3. Quality control before downstream analysis

| QC stage | Illumina | Nanopore | What to review |
|---|---|---|---|
| Raw reads | FastQC | NanoPlot | Read quality, lengths, yield, adapters where applicable |
| Assembly statistics | QUAST | QUAST | Total size, contigs, N50, GC%, unusually short contigs |
| Gene completeness | BUSCO | BUSCO | Conserved marker recovery and duplication |
| Read alignment | BWA-MEM + SAMtools | minimap2 `map-ont` + SAMtools | Mapping rate, depth and coverage breadth |
| Contamination | Kraken2 / CheckM2 where configured | Same | Unexpected taxa or contamination indicators |
| Reference comparison | QUAST with appropriate reference / ANI | Same | Expected genome content and structural differences |
| Structural closure | Review contigs and reference structure | Flye `assembly_info.txt` plus independent validation | Expected replicons and possible circularity |

The previously drafted QC scripts assess FastQC/NanoPlot, QUAST, BUSCO and read coverage. **Kraken2, CheckM2, polishing, and reference-based checks require separate configuration or additional steps**; do not mark them complete unless actually run.

### Suggested review criteria (not universal pass/fail rules)

- BUSCO completeness around **95% or higher** is a useful screening goal, but lineage selection matters and BUSCO does not establish chromosome closure.
- Mean depth around **30× or higher** can be a useful initial benchmark for Illumina bacterial assemblies; examine breadth and uneven coverage rather than depth alone.
- Compare genome size, GC content, and contig structure to appropriately identified *Leptospira* references.
- Investigate unexpected contigs, low-coverage regions, taxonomic inconsistencies, or extensive gene fragmentation.
- *Leptospira* genomes commonly have **two chromosomes**; do not assume that one contig is the required definition of completeness.

A fragmented short-read assembly may still be useful for gene-content analysis, while a polished long-read assembly may be more appropriate for structural comparisons. Suitability depends on the intended downstream analysis.

## 4. Assembly release and provenance

Preserve original assembly FASTA files and their raw reads. After reviewing QC, copy approved versions to a separate directory, for example:

```text
Genomic_Data/
├── 1597/ ... 14064/               # Raw reads by sample
├── assemblies/
│   ├── 1597/contigs.fasta
│   └── 1279/assembly.fasta
├── assembly_QC/
│   ├── illumina/
│   └── nanopore/
└── final_assemblies/              # Only validated, documented FASTA versions
```

Record for each released FASTA:

- Sample ID, sequencing platform and original read filenames.
- Assembler, version, command, SLURM job ID and date.
- Polishing/trim steps, if any, with parameters.
- QC tool versions, database/lineage releases and results.
- Assembly length, contig count, N50, GC%, BUSCO, mapping and coverage summaries.
- Reference genome accession/version, if used.
- SHA-256 checksum of the released FASTA.

## 5. Downstream use

After QC approval, assemblies can support species identification, ANI comparisons, genome annotation (for example, Bakta), OrthoFinder protein orthology analysis, and whole-genome phylogenetics. For Bakta → OrthoFinder, consistently annotate all genomes and supply the resulting `.faa` files; OrthoFinder does **not** take raw genomic FASTA assemblies as protein inputs.

## Limitations

Assembly N50, BUSCO recovery, and mapping rate are complementary indicators, not independent proof of a complete, error-free genome. Nanopore polishing, contamination checks, reference selection, and taxonomic confirmation are especially important when comparing gene content across sequencing platforms.

## Author

**Rosemary Moyo** · University of Connecticut · GitHub: [Makiki69](https://github.com/Makiki69)
