#!/usr/bin/env bash
set -euo pipefail

OUT="all_samples_annotated_variants.tsv"

echo -e "sample\tchrom\tpos\tref\talt\tqual\tfilter\tann" > "$OUT"

for VCF in annotated_vcf/*.annotated.vcf.gz; do
    SAMPLE=$(basename "$VCF" .annotated.vcf.gz)

    bcftools query \
        -f "${SAMPLE}\t%CHROM\t%POS\t%REF\t%ALT\t%QUAL\t%FILTER\t%INFO/ANN\n" \
        "$VCF" >> "$OUT"
done

echo "Wrote $OUT"