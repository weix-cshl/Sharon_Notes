#!/usr/bin/env bash
# Set sample.variation_param / sample.variation_text in many core DBs from a TSV.
#
# Usage: set_sample_rsid.sh ROWS.tsv [--apply] [--replace]
#   ROWS.tsv columns (whitespace separated, '#' comments ok):
#     core_db  rsID  chrom  pos  ref  alt  source_name
#   e.g. oryza_barthii_core_8_108_4 rs352794423 3 24500366 C T rsID_EVA6
#   (dry run by default; --apply writes; --replace backs up and swaps existing rows,
#    otherwise a core that already has sample rows is left alone)
# Connection: MYSQL_HOST (default cabot), MYSQL_USER (default weix), password from
# MYSQL_PWD or ~/.my.cnf, else prompted.
set -euo pipefail
ROWS=${1:?rows tsv}; shift
APPLY=0; REPLACE=0
for a in "$@"; do case $a in --apply) APPLY=1;; --replace) REPLACE=1;; *) echo "bad arg $a" >&2; exit 1;; esac; done
HOST=${MYSQL_HOST:-cabot}; USER=${MYSQL_USER:-weix}
if [ -z "${MYSQL_PWD:-}" ] && [ ! -r ~/.my.cnf ]; then
  read -rsp "MySQL password for $USER@$HOST: " MYSQL_PWD; echo
fi
[ -n "${MYSQL_PWD:-}" ] && export MYSQL_PWD
M="mysql -h $HOST -u $USER"
$M -N -e "select 1" >/dev/null

KEYS="'sample.variation_param','sample.variation_text'"
BACKUP=sample_rsid_backup_$(date +%Y%m%d_%H%M%S).sql
summary=""
while read -r DB RS CHR POS REF ALT SRC; do
  [[ -z "${DB:-}" || $DB == \#* ]] && continue
  PARAM="$RS;vf=$CHR:$POS:${REF}_${ALT}:$SRC"
  echo "=== $DB  $PARAM"
  if ! $M -N -e "show databases like '$DB'" | grep -q .; then
    echo "  SKIP: database not found"; summary+="$DB\tSKIPPED (no DB)\n"; continue; fi
  # the VCF chromosome must be a seq_region name or synonym in the core
  nsr=$($M -N "$DB" -e "select count(*) from seq_region sr join coord_system cs using(coord_system_id)
        where cs.species_id=1 and (sr.name='$CHR' or sr.seq_region_id in
        (select seq_region_id from seq_region_synonym where synonym='$CHR')) and sr.length >= $POS")
  if [ "$nsr" -lt 1 ]; then
    echo "  SKIP: no seq_region/synonym '$CHR' covering $POS"; summary+="$DB\tSKIPPED (chr $CHR)\n"; continue; fi
  existing=$($M -N "$DB" -e "select meta_key, meta_value from meta where species_id=1 and meta_key in ($KEYS)")
  if [ -n "$existing" ]; then
    echo "  existing:"; echo "$existing" | sed 's/^/    /'
    if [ $REPLACE = 0 ]; then summary+="$DB\tSKIPPED (already set; use --replace)\n"; continue; fi
  fi
  if [ $APPLY = 0 ]; then summary+="$DB\tWOULD SET $PARAM\n"; continue; fi
  if [ -n "$existing" ]; then
    { echo "-- $DB"; echo "USE $DB;"
      mysqldump -h "$HOST" -u "$USER" --no-create-info --skip-triggers --compact \
        --where="species_id=1 and meta_key in ($KEYS)" "$DB" meta; } >> "$BACKUP"
  fi
  $M "$DB" -e "start transaction;
    delete from meta where species_id=1 and meta_key in ($KEYS);
    insert into meta (species_id, meta_key, meta_value) values
      (1,'sample.variation_param','$PARAM'), (1,'sample.variation_text','$RS');
    commit;"
  summary+="$DB\tSET $PARAM\n"
done < "$ROWS"

echo; echo "===== SUMMARY"; printf "$summary"
[ -s "$BACKUP" ] && echo "Replaced rows saved to $BACKUP"
exit 0
