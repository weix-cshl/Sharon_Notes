---
name: ensembl-vcf-variation-db
description: >-
  Build a VCF-backed Ensembl variation database for a new genome on cabot and
  publish it in a local Ensembl metadata DB. Covers: create an empty
  `<species>_variation_<eg>_108_<n>` DB from the ensembl-variation schema, copy
  coord_system/seq_region from the core DB, set the VCF meta flags; pick an
  example rsID from an EVA rs_release VCF and load sample.variation_param /
  sample.variation_text into the core DB; add a data_release row and register
  the genome (organism, assembly, genome, genome_database, ...) under a chosen
  data_release_id in ensembl_metadata_subsite108. Use for requests like "build a
  variation database for vitis_viniferat2t", "add an rsID sample to the core",
  "add genome X to the metadata DB under release N", including grape, sorghum,
  maize or rice pan-genome sites.
---

# VCF-backed variation DB + metadata registration (Ensembl 108 sites)

Worked examples (Dec 2026):
- grape release 5, `vitis_viniferat2t` (assembly ASM3070453v1 / GCA_030704535.1):
  [references/vitis_viniferat2t.md](references/vitis_viniferat2t.md)
- rice (oryza-ensembl.gramene.org), remapped EVA rsIDs for 22 genomes,
  18 variation DBs built in one batch, plus the live and ricedev sites:
  [references/oryza_rice_rsid_eva6.md](references/oryza_rice_rsid_eva6.md)

## Step 0: VCF files and the site's VCF config JSON

Before building any DB, put the files where the web code can find them and
describe them in JSON:

- **Files:** `<site>/data_files` links to `/usr/local/vcf`. Place VCFs at
  `/usr/local/vcf/<production_name>/<assembly_name>/` (match the existing
  layout), with a `.tbi` next to each. Copy with `rsync -a` and check with
  `md5sum -c` on the server. If a file of the same name already exists, ask
  before replacing it, and keep a `*.bak_<date>` copy.
- **Names:** take production names from `ENSEMBL_DATASETS` in the site's
  `SiteDefs.pm`. Take assembly names from `<site>/<Species>/Info/Index`.
  Never guess either one.
- **Assembly check:** before trusting that a VCF matches the genome, run
  `scripts/check_vcf_assembly.sh VCF FMT FASTA...`. It compares chromosome
  lengths and REF alleles against each candidate assembly. One near 100% and
  the rest near 25% settles it.
- **JSON:** `<site>/gramene-live/gramene/conf/json/<production_name>_vcf.json`,
  one `collections[]` entry per VCF: `id`, `source_name`, `species`,
  `assembly`, `type: local`, `filename_template` (path under `/usr/local/vcf`,
  with a leading `/`), `use_as_source: 1`, `use_seq_region_synonyms: 1`,
  `chromosomes`, `strict_name_match: 0`. To add to an existing JSON, append a
  collection and keep the rest of the file as it is. Back it up first.
  Validate with Perl `JSON::PP` and check that every `filename_template` and
  its `.tbi` exist. The server may lack python3.
- **ini:** add `DATABASE_VARIATION = <var db>` to the active (lowercase)
  `ini-files/<production_name>.ini` after the DB exists. Back up to
  `.bak_<date>`. Sites (live vs dev, e.g. `/usr/local/ensembl-108ricedev`)
  have separate ini and json folders, and may point the same species at
  different core DBs. Check each one.

## Conventions

- MySQL host `cabot`, user `weix`. Scripts take the password from `MYSQL_PWD`
  (never hard-code it in files that get committed).
- Sites run Ensembl **108** code, so build variation DBs with
  `/usr/local/ensembl-108/ensembl-variation/sql` and name them `*_108_*` even
  when the core DB carries another version (e.g. core `_5_116_5`, variation
  `_5_108_5`). Ask the user for the exact DB names; do not rename a core DB
  without being told to.
- Back up any metadata table before you change it
  (`mysqldump ... > scratchpad/<name>.sql`) and tell the user where it is.

## Step 1 — Create the variation DB

`scripts/create_vardb.sh CORE_DB VAR_DB PRODUCTION_NAME [SCHEMA_DIR]`

It does exactly what the original sorghum note did:

1. `create database`, load `table.sql` and `attrib_entries.sql`.
2. `mysqldump CORE_DB coord_system seq_region | mysql VAR_DB`.
3. meta: `species.production_name`, `variation_source.vcf=1`,
   `variation_source.database=0`, `species.division=EnsemblPlants`
   (all with `species_id=1`).
4. Delete coord systems (and their seq_regions) whose `attrib` is NULL.
5. Print coord_system, seq_region count and meta for checking.

Gotcha: `table.sql` already inserts `schema_type=variation` and
`schema_version`. Don't insert them again, or you get duplicate rows.
If the user explicitly wants a newer schema (e.g. 116) and there is no local
checkout, check that `release/<N>` table.sql matches the newest local one, and
then apply the upstream `patch_<N-1>_<N>_a.sql`.

## Step 2 — Example rsID → core `sample.variation_*`

`scripts/pick_rsid.sh VCF_URL CHROM POS` downloads the VCF into the scratchpad and prints
the 5 biallelic SNPs nearest `CHROM:POS`. Use the core's
`sample.location_param` / `sample.gene_param` region so the example sits next to
the sample gene.

Then insert (species_id=1):

```
sample.variation_param  <rsID>;vf=<VCF CHROM>:<POS>:<REF>_<ALT>:<SOURCE_NAME>
sample.variation_text   <rsID>
```

- `<VCF CHROM>` is the chromosome as written in the VCF (e.g. `2`). It must
  exist as a seq_region name or synonym in the core. Check this with
  `seq_region_synonym`.
- `<SOURCE_NAME>` must equal the source name in the site's VCF config JSON
  (grape: `EVA_R9`; sorghum: `EVA2024rsID_PRJEB51985`; rice: `rsID_EVA6`). Ask the user if you don't know it.

**Many genomes at once:** `scripts/set_sample_rsid.sh ROWS.tsv [--apply] [--replace]`
(columns `core_db rsID chrom pos ref alt source_name`; dry run by default).
It checks that the chromosome name/synonym exists and covers the position.
A core that already has sample rows is skipped unless `--replace` is given;
with `--replace`, the old rows are dumped to a `.sql` file first. When one rsID
is shared across a pan-genome (rice: `rs352794423`), look up its position in
each genome's own VCF. Where it is absent, take the nearest biallelic SNP to
the site's example region (`<site>/<Species>/Info/Index` links to `Location/View?r=...`)
and check that the position has only one record.
Example input: [references/oryza_sample_rsid.tsv](references/oryza_sample_rsid.tsv).

**Switching a genome to a new (VCF) variation DB? Replace its sample too.** The old
sample (e.g. `Chr01_465_A_T`) usually only exists in the retired DB, so the Info/Index
"Example variant" link breaks with no error in the log. Use `--replace` (a plain add
skips cores that already have rows), read the rows back, then run `restart_server -r`
so the cached config is rebuilt. Worked case: azucena, in
[references/oryza_rice_rsid_eva6.md](references/oryza_rice_rsid_eva6.md#debug-broken-azucena-example-link-ricedev-2026-12-20).

**No DB password in the session?** Don't ask for it and don't type it.
Write the batch script so the user runs it (it reads `MYSQL_PWD` or `~/.my.cnf`,
or prompts with `read -s`), and have them paste the summary back.

EVA gotcha: in `rs_releases/release_N/by_species/<sp>/<asm>/`, the
`*_merged_ids.vcf.gz` file can be header-only. Check `README_rs_ids_counts.txt`.
The active rsIDs are in `*_current_ids.vcf.gz`. The FTP sometimes returns an
empty reply, so retry with `curl --retry 3 -C -`.

## Step 3 — data_release row

The upstream unique key is `(ensembl_version, ensembl_genomes_version)`, which
blocks a second subsite that reuses an EG number (maize rel 5 = id 56, grape rel 5).
It was widened once on cabot:

```sql
alter table data_release drop index ensembl_version,
  add unique key ensembl_version (ensembl_version, ensembl_genomes_version, release_date);
insert into data_release (ensembl_version, ensembl_genomes_version, release_date)
  values (108, 5, '2026-12-10');   -- -> data_release_id 59
```

## Step 4 — Register the genome under that data_release_id

**Do not use `metadata_updater.pl` when another release shares the same EG number.**
`MetadataUpdater.pm` finds the release by `fetch_by_ensembl_genomes_release($eg)`
alone, so it can attach the genome to the wrong release, e.g. maize's 56
instead of 59. Use `scripts/register_genome.sh` instead. It reads everything from the core DB's meta:

`scripts/register_genome.sh DATA_RELEASE_ID CORE_DB [VAR_DB] [VAR_SOURCE] [VAR_COUNT]`

It inserts, mirroring what the updater writes for an existing genome:

| table | rows |
|---|---|
| organism | production_name, url, display/scientific name, taxonomy_id (reused if present) |
| assembly | accession, name, default, level, toplevel base_count (reused if present) |
| assembly_sequence | every seq_region name plus every synonym (only for a new assembly) |
| genome | release, division 5, genebuild = `genebuild.start_date`, has_variations |
| genome_database | core (+ variation) dbname, species_id 1 |
| genome_annotation | genebuild_method, nProteinCoding |
| genome_variation | `variations / VAR_SOURCE / VAR_COUNT` |
| genome_event | `new_assembly` / `other`, source `Manual` |

It refuses to run if the organism already has a genome in that release.
compara and synteny flags are left at 0. Set them later, if the genome joins a compara DB.

Verify:

```sql
select g.genome_id,o.name,a.assembly_name,gd.dbname,gd.type
from genome g join organism o using(organism_id) join assembly a using(assembly_id)
join genome_database gd using(genome_id) where g.data_release_id=<ID>;
```

Remind the user that other genomes from the previous release of that site are
not carried over unless asked. For carry-over SQL, see the
`sorghumbase-release11-metadata-rollforward` skill.
