#!/usr/bin/env bash
# Download an EVA rs_release VCF and print the biallelic SNPs nearest CHROM:POS.
# Usage: pick_rsid.sh VCF_URL CHROM POS [OUT_DIR] [N]
# Use the *_current_ids.vcf.gz file; *_merged_ids can be header-only.
set -euo pipefail
URL=${1:?vcf url}; CHROM=${2:?chrom as in VCF}; POS=${3:?position}
OUT=${4:-${TMPDIR:-/tmp}/eva_vcf}; N=${5:-5}
mkdir -p "$OUT"; F="$OUT/$(basename "$URL")"
[[ -s $F ]] || curl -sS --retry 3 -C - -o "$F" "$URL"

nrec=$(gunzip -c "$F" | grep -vc '^#' || true)
echo "file: $F  records: $nrec" >&2
[[ $nrec -gt 0 ]] || { echo "No records (merged_ids?). Try *_current_ids.vcf.gz" >&2; exit 1; }

echo "CHROM counts:" >&2; gunzip -c "$F" | grep -v '^#' | cut -f1 | uniq -c | head -30 >&2
gunzip -c "$F" | awk -F'\t' -v c="$CHROM" -v p="$POS" \
  '$1==c && length($4)==1 && length($5)==1 {d=$2-p; if(d<0)d=-d; print d"\t"$0}' \
  | sort -n | head -"$N"
