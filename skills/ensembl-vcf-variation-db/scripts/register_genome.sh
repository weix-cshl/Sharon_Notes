#!/usr/bin/env bash
# Register a genome (core + optional VCF variation DB) under an existing
# data_release_id in an Ensembl metadata DB, without metadata_updater.pl
# (which picks the release by EG version alone).
# Usage: MYSQL_PWD=... register_genome.sh DATA_RELEASE_ID CORE_DB [VAR_DB] [VAR_SOURCE] [VAR_COUNT]
set -euo pipefail
REL=${1:?data_release_id}; CORE=${2:?core db}; VAR=${3:-}; VSRC=${4:-}; VCNT=${5:-0}
HOST=${MYSQL_HOST:-cabot}; USER=${MYSQL_USER:-weix}
META_DB=${META_DB:-ensembl_metadata_subsite108}
BACKUP_DIR=${BACKUP_DIR:-${TMPDIR:-/tmp}}
: "${MYSQL_PWD:?set MYSQL_PWD}"; export MYSQL_PWD
M="mysql -h $HOST -u $USER"; C="$M -N $CORE"; MD="$M $META_DB"

meta() { $C -e "select meta_value from meta where meta_key='$1' and species_id=1 limit 1"; }
sq()   { printf "%s" "$1" | sed "s/'/''/g"; }

PROD=$(meta species.production_name); URL=$(meta species.url)
DISP=$(meta species.display_name); SCI=$(meta species.scientific_name)
TAX=$(meta species.taxonomy_id); SPTAX=$(meta species.species_taxonomy_id); SPTAX=${SPTAX:-$TAX}
ACC=$(meta assembly.accession); ANAME=$(meta assembly.name); ADEF=$(meta assembly.default)
GB=$(meta genebuild.start_date); GBM=$(meta genebuild.method)
BASES=$($C -e "select sum(length) from seq_region sr join seq_region_attrib a using(seq_region_id) join attrib_type t using(attrib_type_id) where t.code='toplevel'")
NPC=$($C -e "select count(*) from gene where biotype='protein_coding'")
echo "prod=$PROD acc=$ACC asm=$ANAME bases=$BASES genebuild=$GB pc=$NPC"

$MD -N -e "select data_release_id from data_release where data_release_id=$REL" | grep -q . \
  || { echo "ERROR: data_release_id $REL not found" >&2; exit 1; }
if $MD -N -e "select 1 from genome g join organism o using(organism_id) where g.data_release_id=$REL and o.name='$PROD'" | grep -q .; then
  echo "ERROR: $PROD already registered in release $REL" >&2; exit 1; fi

B="$BACKUP_DIR/${META_DB}_pre_${PROD}_$(date +%Y%m%d%H%M%S).sql"
mysqldump -h "$HOST" -u "$USER" "$META_DB" organism assembly assembly_sequence genome genome_database \
  genome_annotation genome_variation genome_event > "$B"; echo "backup: $B"

ORG=$($MD -N -e "select organism_id from organism where name='$PROD'")
if [[ -z $ORG ]]; then
  ORG=$($MD -N -e "insert into organism (taxonomy_id, species_taxonomy_id, name, url_name, display_name, scientific_name)
    values ($TAX, $SPTAX, '$PROD', '$(sq "$URL")', '$(sq "$DISP")', '$(sq "$SCI")'); select last_insert_id()")
fi
NEWASM=0
ASM=$($MD -N -e "select assembly_id from assembly where assembly_accession='$ACC' and assembly_name='$(sq "$ANAME")' limit 1")
if [[ -z $ASM ]]; then
  ASM=$($MD -N -e "insert into assembly (assembly_accession, assembly_name, assembly_default, assembly_level, base_count)
    values ('$ACC', '$(sq "$ANAME")', '$(sq "$ADEF")', 'chromosome', $BASES); select last_insert_id()"); NEWASM=1
fi
HASVAR=0; [[ -n $VAR ]] && HASVAR=1
G=$($MD -N -e "insert into genome (data_release_id, assembly_id, organism_id, genebuild, division_id, has_pan_compara,
   has_variations, has_peptide_compara, has_genome_alignments, has_synteny, has_other_alignments, has_microarray, website_packed)
   values ($REL, $ASM, $ORG, '$(sq "$GB")', 5, 0, $HASVAR, 0, 0, 0, 0, 0, 0); select last_insert_id()")
GDC=$($MD -N -e "insert into genome_database (genome_id, dbname, species_id, type) values ($G, '$CORE', 1, 'core'); select last_insert_id()")
$MD -e "insert into genome_annotation (genome_id, type, value, genome_database_id) values
  ($G,'genebuild_method','$(sq "$GBM")',$GDC), ($G,'nProteinCoding','$NPC',$GDC);
  insert into genome_event (genome_id, type, source, creation_time, details) values
  ($G,'new_assembly','Manual',now(),'{\"email\":null,\"database\":\"$CORE\",\"comment\":null}')"
if [[ -n $VAR ]]; then
  GDV=$($MD -N -e "insert into genome_database (genome_id, dbname, species_id, type) values ($G, '$VAR', 1, 'variation'); select last_insert_id()")
  $MD -e "insert into genome_event (genome_id, type, source, creation_time, details) values
    ($G,'other','Manual',now(),'{\"email\":null,\"database\":\"$VAR\",\"comment\":null}')"
  [[ -n $VSRC ]] && $MD -e "insert into genome_variation (genome_id, type, name, count, genome_database_id)
    values ($G,'variations','$(sq "$VSRC")',$VCNT,$GDV)"
fi
if [[ $NEWASM == 1 ]]; then
  $C -e "select name from seq_region union select synonym from seq_region_synonym" \
   | while read -r n; do echo "($ASM,'$(sq "$n")',NULL)"; done | paste -sd, \
   | sed "s/^/insert into assembly_sequence (assembly_id,name,acc) values /" | $MD
fi

$MD -e "select g.genome_id, o.name, a.assembly_name, a.assembly_accession, g.genebuild, g.has_variations
  from genome g join organism o using(organism_id) join assembly a using(assembly_id) where g.genome_id=$G;
  select * from genome_database where genome_id=$G;
  select count(*) assembly_sequences from assembly_sequence where assembly_id=$ASM"
