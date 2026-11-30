# SARS-CoV-2 Genomic Variation & Evolutionary Dynamics

Bioinformatics workflow developed for an MSc dissertation at Atlantic Technological University (ATU) to filter NCBI SRA metadata, download and quality-check paired-end Illumina runs, align reads to the SARS-CoV-2 reference genome (`NC_045512.2`), call and functionally annotate variants (`SnpEff`), generate consensus sequences, and profile clades and lineages (`Nextclade`, `Pangolin`) across 111 quality-filtered samples.

## Workflow Steps
1. **Metadata Filtering & Sampling (`select_good_srrs.py`)** — Filters SRA run tables (Illumina paired-end viral RNA, base and read-length thresholds, valid dates, deduplication by `BioSample`) and samples runs reproducibly (`--n-per-file 30`).
2. **Download & FASTQ Compression (`download_selected_srrs.sh`)** — Downloads runs with `prefetch`, extracts paired-end FASTQ files with `fasterq-dump`, and compresses outputs with `gzip`.
3. **Quality Control & Filtering** — Evaluates reads with `FastQC` and `MultiQC`, isolates low-quality runs (`exclude_bad_qc_runs.txt`), and retains 111 high-quality samples (`selected_runs_after_fastqc.txt`).
4. **Alignment & Variant Calling (`run_variant_calling.sh`, `make_variant_table.sh`)** — Maps reads against `NC_045512.2` with `BWA-MEM`, sorts and indexes BAM files with `samtools`, calls variants with `bcftools mpileup` / `bcftools call`, flags low-quality calls (`QUAL<30 || DP<20`), indexes VCF files with `bgzip` and `tabix`, and compiles `all_samples_variants.tsv` and `recurrent_mutation_counts.txt`.
5. **Functional Annotation (`annotate_variants_snpeff.sh`, `make_annotated_variant_table.sh`, `parse_snpeff_annotations.py`)** — Annotates variants with `SnpEff` (`NC_045512.2`), extracts `INFO/ANN` fields, parses primary functional annotations into `all_samples_annotated_variants_clean.tsv`, and counts recurring protein changes.
6. **Consensus & Clade / Lineage Analysis** — Generates consensus FASTA sequences with `bcftools consensus` and profiles clades, lineages, and amino acid changes using `Nextclade` and `Pangolin`.

## Contents
* `select_good_srrs.py` — Metadata filtering and reproducible run selection script.
* `download_selected_srrs.sh` — Automated SRA download and FASTQ compression script.
* `run_variant_calling.sh` — Read alignment, BAM sorting/indexing, variant calling, filtering, and VCF indexing script.
* `make_variant_table.sh` — Tabular variant aggregation script.
* `annotate_variants_snpeff.sh` — `SnpEff` functional annotation and VCF indexing script.
* `make_annotated_variant_table.sh` — Annotated variant TSV export script.
* `parse_snpeff_annotations.py` — Parser converting raw `SnpEff` `ANN` fields into a clean TSV table.
* `RESEARCH DISSERTATION 1.pdf` — Full MSc dissertation manuscript.