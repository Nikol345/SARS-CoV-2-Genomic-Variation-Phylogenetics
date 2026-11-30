#!/usr/bin/env python3

import csv

inp = "all_samples_annotated_variants.tsv"
out = "all_samples_annotated_variants_clean.tsv"

with open(inp, newline="") as f_in, open(out, "w", newline="") as f_out:
    reader = csv.DictReader(f_in, delimiter="\t")

    fields = [
        "sample", "chrom", "pos", "ref", "alt", "qual", "filter",
        "effect", "impact", "gene", "feature_id", "hgvs_c", "hgvs_p"
    ]

    writer = csv.DictWriter(f_out, fieldnames=fields, delimiter="\t")
    writer.writeheader()

    for row in reader:
        ann = row.get("ann", "")

        if not ann or ann == ".":
            writer.writerow({
                "sample": row["sample"],
                "chrom": row["chrom"],
                "pos": row["pos"],
                "ref": row["ref"],
                "alt": row["alt"],
                "qual": row["qual"],
                "filter": row["filter"],
                "effect": "",
                "impact": "",
                "gene": "",
                "feature_id": "",
                "hgvs_c": "",
                "hgvs_p": "",
            })
            continue

        first_ann = ann.split(",")[0]
        parts = first_ann.split("|")

        writer.writerow({
            "sample": row["sample"],
            "chrom": row["chrom"],
            "pos": row["pos"],
            "ref": row["ref"],
            "alt": row["alt"],
            "qual": row["qual"],
            "filter": row["filter"],
            "effect": parts[1] if len(parts) > 1 else "",
            "impact": parts[2] if len(parts) > 2 else "",
            "gene": parts[3] if len(parts) > 3 else "",
            "feature_id": parts[6] if len(parts) > 6 else "",
            "hgvs_c": parts[9] if len(parts) > 9 else "",
            "hgvs_p": parts[10] if len(parts) > 10 else "",
        })

print(f"Wrote {out}")