#!/usr/bin/env bash
set -euo pipefail

RUNS_FILE="selected_120_runs.txt"
THREADS=4
MAX_SIZE="20G"

SRA_DIR="sra"
FASTQ_DIR="fastq"
LOG_DIR="logs"
TMP_DIR="tmp"

mkdir -p "$SRA_DIR" "$FASTQ_DIR" "$LOG_DIR" "$TMP_DIR"

if [[ ! -f "$RUNS_FILE" ]]; then
    echo "ERROR: Cannot find $RUNS_FILE"
    echo "Make sure selected_120_runs.txt is in this folder."
    exit 1
fi

command -v prefetch >/dev/null 2>&1 || {
    echo "ERROR: prefetch not found. Install NCBI SRA Toolkit first."
    exit 1
}
command -v fasterq-dump >/dev/null 2>&1 || {
    echo "ERROR: fasterq-dump not found. Install NCBI SRA Toolkit first."
    exit 1
}
command -v gzip >/dev/null 2>&1 || {
    echo "ERROR: gzip not found."
    exit 1
}

echo "Starting SRR download and FASTQ conversion"
echo "Runs file: $RUNS_FILE"
echo "Threads: $THREADS"
echo

TOTAL=$(grep -v '^[[:space:]]*$' "$RUNS_FILE" | wc -l)
COUNT=0

while read -r RUN; do
    [[ -z "$RUN" ]] && continue
    COUNT=$((COUNT + 1))
    echo "============================================================"
    echo "[$COUNT / $TOTAL] Processing $RUN"
    echo "============================================================"

    R1_GZ="$FASTQ_DIR/${RUN}_1.fastq.gz"
    R2_GZ="$FASTQ_DIR/${RUN}_2.fastq.gz"

    if [[ -f "$R1_GZ" && -f "$R2_GZ" ]]; then
        echo "FASTQ files already exist for $RUN — skipping."
        continue
    fi

    echo "Step 1: prefetch $RUN"
    prefetch "$RUN" \
        --output-directory "$SRA_DIR" \
        --max-size "$MAX_SIZE" \
        > "$LOG_DIR/${RUN}.prefetch.log" 2>&1

    echo "Step 2: fasterq-dump $RUN"
    fasterq-dump "$RUN" \
        --outdir "$FASTQ_DIR" \
        --temp "$TMP_DIR" \
        --split-files \
        --threads "$THREADS" \
        > "$LOG_DIR/${RUN}.fasterq-dump.log" 2>&1

    echo "Step 3: compress FASTQ files"
    if [[ -f "$FASTQ_DIR/${RUN}_1.fastq" ]]; then
        gzip -f "$FASTQ_DIR/${RUN}_1.fastq"
    fi
    if [[ -f "$FASTQ_DIR/${RUN}_2.fastq" ]]; then
        gzip -f "$FASTQ_DIR/${RUN}_2.fastq"
    fi
    if [[ -f "$FASTQ_DIR/${RUN}.fastq" ]]; then
        gzip -f "$FASTQ_DIR/${RUN}.fastq"
    fi

    echo "Finished $RUN"
done < "$RUNS_FILE"

echo
echo "All downloads/conversions finished."
echo "FASTQ files are in: $FASTQ_DIR"
echo "Logs are in: $LOG_DIR"