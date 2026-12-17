#!/usr/bin/env bash
# Create an empty VCF-backed Ensembl variation DB from a core DB.
# Usage: MYSQL_PWD=... create_vardb.sh CORE_DB VAR_DB PRODUCTION_NAME [SCHEMA_DIR]
set -euo pipefail
CORE_DB=${1:?core db}; VAR_DB=${2:?variation db}; PROD=${3:?production name}
SCHEMA_DIR=${4:-/usr/local/ensembl-108/ensembl-variation/sql}
HOST=${MYSQL_HOST:-cabot}; USER=${MYSQL_USER:-weix}
: "${MYSQL_PWD:?set MYSQL_PWD}"; export MYSQL_PWD
M="mysql -h $HOST -u $USER"

if $M -N -e "show databases like '$VAR_DB'" | grep -q .; then
  echo "ERROR: $VAR_DB already exists" >&2; exit 1; fi

$M -e "create database $VAR_DB"
$M "$VAR_DB" < "$SCHEMA_DIR/table.sql"
$M "$VAR_DB" < "$SCHEMA_DIR/attrib_entries.sql"
mysqldump -h "$HOST" -u "$USER" "$CORE_DB" coord_system seq_region | $M "$VAR_DB"

# table.sql already inserts schema_type / schema_version
$M "$VAR_DB" -e "insert into meta (species_id, meta_key, meta_value) values
 (1,'species.production_name','$PROD'),
 (1,'variation_source.vcf','1'),
 (1,'variation_source.database','0'),
 (1,'species.division','EnsemblPlants')"

$M "$VAR_DB" -e "delete sr.*, cs.* from seq_region sr join coord_system cs using(coord_system_id) where cs.attrib is NULL"

$M "$VAR_DB" -e "select * from coord_system;
 select count(*) seq_regions from seq_region;
 select * from meta where meta_key<>'patch';
 select count(*) attribs from attrib"
