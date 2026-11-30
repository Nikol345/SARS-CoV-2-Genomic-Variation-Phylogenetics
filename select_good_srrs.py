#!/usr/bin/env python3
from pathlib import Path
import argparse
import pandas as pd


def clean_dates(df):
    df["Collection_dt"] = pd.to_datetime(
        df.get("Collection_Date"),
        errors="coerce",
        dayfirst=True
    )
    return df


def filter_good_metadata(
    df,
    min_bases=20_000_000,
    max_bases=500_000_000,
    min_avgspotlen=150,
    max_avgspotlen=700,
):
    df = df.copy()
    df = clean_dates(df)
    df["Bases_num"] = pd.to_numeric(df.get("Bases"), errors="coerce")
    df["AvgSpotLen_num"] = pd.to_numeric(df.get("AvgSpotLen"), errors="coerce")

    mask = (
        df["Run"].notna()
        & df["Collection_dt"].notna()
        & df["Platform"].astype(str).str.upper().str.contains("ILLUMINA", na=False)
        & df["LibraryLayout"].astype(str).str.upper().eq("PAIRED")
        & df["LibrarySource"].astype(str).str.upper().str.contains("VIRAL RNA", na=False)
        & df["Bases_num"].between(min_bases, max_bases)
        & df["AvgSpotLen_num"].between(min_avgspotlen, max_avgspotlen)
    )

    if "Consent" in df.columns:
        mask &= df["Consent"].astype(str).str.lower().eq("public")
    if "DATASTORE filetype" in df.columns:
        mask &= df["DATASTORE filetype"].astype(str).str.contains(
            "fastq|sra", case=False, na=False
        )

    good = df.loc[mask].copy()
    if "BioSample" in good.columns:
        good = good.sort_values("Bases_num", ascending=False).drop_duplicates("BioSample")
    return good


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--n-per-file", type=int, default=30)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--out", default="selected_120_srr_runs.csv")
    parser.add_argument("--runs-out", default="selected_120_runs.txt")
    parser.add_argument("csv_files", nargs="+")
    args = parser.parse_args()

    selected = []
    summary_rows = []
    for csv_file in args.csv_files:
        path = Path(csv_file)
        df = pd.read_csv(path)
        df["source_file"] = path.name
        good = filter_good_metadata(df)
        n = min(args.n_per_file, len(good))
        if n < args.n_per_file:
            print(f"WARNING: only {n} eligible runs found in {path.name}")
        pick = good.sample(n=n, random_state=args.seed).copy()
        pick["selection_group"] = path.stem
        selected.append(pick)
        summary_rows.append({
            "file": path.name,
            "raw_rows": len(df),
            "eligible_rows": len(good),
            "selected_rows": len(pick),
            "date_min": str(good["Collection_dt"].min().date()) if len(good) else "",
            "date_max": str(good["Collection_dt"].max().date()) if len(good) else "",
        })

    final = pd.concat(selected, ignore_index=True)
    keep_cols = [
        "selection_group", "Run", "BioSample", "BioProject", "SRA Study",
        "Collection_Date", "Collection_dt", "geo_loc_name", "geo_loc_name_country",
        "Platform", "Instrument", "LibraryLayout", "LibrarySelection", "LibrarySource",
        "Assay Type", "AvgSpotLen", "Bases", "Bytes", "DATASTORE filetype",
        "Sample Name", "isolate", "source_file"
    ]
    keep_cols = [c for c in keep_cols if c in final.columns]
    final = final[keep_cols].sort_values(["selection_group", "Collection_dt", "Run"])
    final.to_csv(args.out, index=False)
    final["Run"].to_csv(args.runs_out, index=False, header=False)

    print("\nSelection summary")
    print(pd.DataFrame(summary_rows).to_string(index=False))
    print(f"\nWrote: {args.out}")
    print(f"Wrote: {args.runs_out}")
    print(f"Total selected runs: {len(final)}")


if __name__ == "__main__":
    main()