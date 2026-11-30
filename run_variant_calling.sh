#!/usr/bin/env bash
set -euo pipefail

RUNS_FILE="selected_runs_after_fastqc.txt"

REF="reference/NC_045512.2.fasta"
FASTQ_DIR="fastq"
BAM_DIR="bam"
VCF_DIR="vcf"
LOG_DIR="variant_logs"

THREADS=4

mkdir -p "$BAM_DIR" "$VCF_DIR" "$LOG_DIR"

if [[ ! -f "$RUNS_FILE" ]]; then
    echo "ERROR: Cannot find $RUNS_FILE"
    exit 1
fi

if [[ ! -f "$REF" ]]; then
    echo "ERROR: Cannot find reference FASTA: $REF"
    exit 1
fi

while read -r RUN; do
    [[ -z "$RUN" ]] && continue

    echo "============================================================"
    echo "Processing $RUN"
    echo "============================================================"

    R1="${FASTQ_DIR}/${RUN}_1.fastq.gz"
    R2="${FASTQ_DIR}/${RUN}_2.fastq.gz"

    if [[ ! -f "$R1" || ! -f "$R2" ]]; then
        echo "WARNING: Missing FASTQ pair for $RUN, skipping"
        echo "$RUN" >> "$LOG_DIR/missing_fastq.txt"
        continue
    fi

    SORTED_BAM="${BAM_DIR}/${RUN}.sorted.bam"
    RAW_BCF="${VCF_DIR}/${RUN}.raw.bcf"
    RAW_VCF="${VCF_DIR}/${RUN}.raw.vcf"
    FILT_VCF="${VCF_DIR}/${RUN}.filtered.vcf"

    echo "Step 1: Align reads with BWA-MEM"
    bwa mem -t "$THREADS" "$REF" "$R1" "$R2" \
        2> "$LOG_DIR/${RUN}.bwa.log" \
        | samtools sort -@ "$THREADS" -o "$SORTED_BAM"

    echo "Step 2: Index BAM"
    samtools index "$SORTED_BAM"

    echo "Step 3: Alignment statistics"
    samtools flagstat "$SORTED_BAM" > "$LOG_DIR/${RUN}.flagstat.txt"

    echo "Step 4: Variant calling"
    bcftools mpileup \
        -f "$REF" \
        -Ou \
        "$SORTED_BAM" \
        2> "$LOG_DIR/${RUN}.mpileup.log" \
        | bcftools call \
            -mv \
            -Ob \
            -o "$RAW_BCF" \
            2> "$LOG_DIR/${RUN}.call.log"

    echo "Step 5: Convert raw BCF to VCF"
    bcftools view "$RAW_BCF" -Ov -o "$RAW_VCF"

    echo "Step 6: Filter variants"
    bcftools filter \
        -s LowQual \
        -e 'QUAL<30 || DP<20' \
        "$RAW_VCF" \
        -Ov \
        -o "$FILT_VCF"

    echo "Step 7: Compress and index final VCF"
    bgzip -f "$FILT_VCF"
    tabix -f -p vcf "${FILT_VCF}.gz"

    echo "Finished $RUN"

done < "$RUNS_FILE"

echo
echo "Variant calling complete."
echo "BAM files: $BAM_DIR"
echo "VCF files: $VCF_DIR"
echo "Logs: $LOG_DIR"