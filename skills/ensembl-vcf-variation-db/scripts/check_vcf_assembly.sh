#!/usr/bin/env bash
# Which assembly was a VCF made against? For each FASTA, compare chromosome
# lengths with the VCF's max positions and check REF alleles of sampled SNPs.
#
# Usage: check_vcf_assembly.sh VCF.gz CHR_PREFIX_FMT FASTA [FASTA ...]
#   CHR_PREFIX_FMT: printf format turning a VCF chrom number into the FASTA name,
#                   e.g. 'Chr%02d' (VCF "3" -> "Chr03") or '%s' (same name)
#   Needs samtools and tabix. The FASTA must be indexed (.fai) or writable
#   next to it; otherwise symlink it into a scratch dir first.
# Example (IR64, Dec 2026): RS1 100% REF match, RS2 23% -> VCF is on RS1.
set -euo pipefail
VCF=${1:?vcf.gz}; FMT=${2:?chrom name format}; shift 2
[ $# -ge 1 ] || { echo "give at least one FASTA" >&2; exit 1; }
EVERY=${EVERY:-1500}; MAXN=${MAXN:-3000}
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

# sampled biallelic SNPs: fasta_name pos ref
zcat "$VCF" | awk -F'\t' -v f="$FMT" -v e="$EVERY" \
  '!/^#/ && length($4)==1 && length($5)==1 && NR%e==0 {printf f"\t%s\t%s\n", $1, $2, $4}' \
  | head -"$MAXN" > "$TMP/snps" || true   # head closes the pipe early (SIGPIPE)
echo "sampled SNPs: $(wc -l < "$TMP/snps")"
tabix -l "$VCF" > "$TMP/chroms"

for FA in "$@"; do
  [ -e "$FA.fai" ] || samtools faidx "$FA"
  echo "== $FA"
  printf "  %-8s %12s %12s %s\n" chrom fasta_len vcf_maxpos fits
  while read -r c; do
    n=$(printf "$FMT" "$c")
    len=$(awk -v n="$n" '$1==n{print $2}' "$FA.fai")
    max=$(tabix "$VCF" "$c" | tail -1 | cut -f2 || true)
    fits=yes
    if [ -z "$len" ]; then fits="no seq"; elif [ "$max" -gt "$len" ]; then fits=NO; fi
    printf "  %-8s %12s %12s %s\n" "$c" "${len:--}" "$max" "$fits"
  done < "$TMP/chroms"
  awk '{print $1":"$2"-"$2}' "$TMP/snps" | xargs samtools faidx "$FA" 2>/dev/null \
    | grep -v '>' | tr a-z A-Z > "$TMP/bases"
  paste "$TMP/snps" "$TMP/bases" | awk '{t++; if($3==$4)m++}
    END{printf "  REF match: %d/%d (%.1f%%)\n", m, t, 100*m/t}'
done
