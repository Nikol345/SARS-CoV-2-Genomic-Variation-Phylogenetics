#!/usr/bin/env bash
set -euo pipefail

OUT="all_samples_variants.tsv"

echo -e "sample\tchrom\tpos\tref\talt\tqual\tfilter\tdepth" > "$OUT"

for VCF in vcf/*.filtered.vcf.gz; do
    SAMPLE=$(basename "$VCF" .filtered.vcf.gz)

    bcftools query \
        -f "${SAMPLE}\t%CHROM\t%POS\t%REF\t%ALT\t%QUAL\t%FILTER\t%INFO/DP\n" \
        "$VCF" >> "$OUT"
done

echo "Wrote $OUT"