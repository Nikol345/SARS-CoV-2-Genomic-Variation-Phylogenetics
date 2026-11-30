#!/usr/bin/env bash
set -euo pipefail

GENOME="NC_045512.2"
VCF_DIR="vcf"
OUT_DIR="annotated_vcf"
LOG_DIR="annotation_logs"

mkdir -p "$OUT_DIR" "$LOG_DIR"

for VCF in ${VCF_DIR}/*.filtered.vcf.gz; do
    SAMPLE=$(basename "$VCF" .filtered.vcf.gz)

    echo "Annotating $SAMPLE"

    snpEff \
        -v "$GENOME" \
        "$VCF" \
        > "${OUT_DIR}/${SAMPLE}.annotated.vcf" \
        2> "${LOG_DIR}/${SAMPLE}.snpeff.log"

    bgzip -f "${OUT_DIR}/${SAMPLE}.annotated.vcf"
    tabix -f -p vcf "${OUT_DIR}/${SAMPLE}.annotated.vcf.gz"
done

echo "Annotation complete."