# ensembl-vcf-variation-db

A [Claude Code](https://claude.com/claude-code) skill for adding a new genome with
VCF-served variation to an Ensembl 108–based site (Gramene / SorghumBase / grape
subsites):

1. build an empty `*_variation_*_108_*` DB from a core DB (schema, attribs,
   coord_system/seq_region, VCF meta flags);
2. pick an example rsID from an EVA rs_release VCF and load it into the core as
   `sample.variation_param` / `sample.variation_text`;
3. register the genome under a chosen `data_release_id` in the site's Ensembl
   metadata DB, without `metadata_updater.pl`'s release-lookup ambiguity.

See [SKILL.md](SKILL.md) for the workflow and gotchas, and
[references/vitis_viniferat2t.md](references/vitis_viniferat2t.md) for the
worked grape T2T example.

## Layout

- `SKILL.md`: the skill (workflow + gotchas)
- `scripts/create_vardb.sh`: step 1
- `scripts/pick_rsid.sh`: step 2 helper (nearest biallelic SNPs to a position)
- `scripts/register_genome.sh`: step 4 (metadata registration, with a backup first)
- `references/vitis_viniferat2t.md`: worked example

## Usage

Copy the directory into `~/.claude/skills/`. Scripts take connection settings
from `MYSQL_HOST` (default `cabot`), `MYSQL_USER` (default `weix`) and
`MYSQL_PWD` (required). `register_genome.sh` also takes `META_DB` and `BACKUP_DIR`.
