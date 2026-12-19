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

Before step 1, put the VCFs under `/usr/local/vcf/<species>/<assembly>/`
and describe them in the site's `<species>_vcf.json` (step 0 in SKILL.md).

See [SKILL.md](SKILL.md) for the workflow and gotchas. Worked examples:
[references/vitis_viniferat2t.md](references/vitis_viniferat2t.md) (grape T2T)
and [references/oryza_rice_rsid_eva6.md](references/oryza_rice_rsid_eva6.md)
(rice: 22 genomes of remapped EVA rsIDs, 18 variation DBs, live and dev sites).

## Layout

- `SKILL.md`: the skill (workflow + gotchas)
- `scripts/create_vardb.sh`: step 1
- `scripts/pick_rsid.sh`: step 2 helper (nearest biallelic SNPs to a position)
- `scripts/register_genome.sh`: step 4 (metadata registration, with a backup first)
- `scripts/set_sample_rsid.sh`: step 2 for many cores from a TSV (dry run, `--apply`, `--replace`)
- `scripts/check_vcf_assembly.sh`: which assembly a VCF was made against (lengths + REF match)
- `references/vitis_viniferat2t.md`: worked example (grape)
- `references/oryza_rice_rsid_eva6.md`: worked example (rice pan-genome, EVA6 rsIDs)
- `references/oryza_sample_rsid.tsv`: example input for `set_sample_rsid.sh`

## Usage

Copy the directory into `~/.claude/skills/`. Scripts take connection settings
from `MYSQL_HOST` (default `cabot`), `MYSQL_USER` (default `weix`) and
`MYSQL_PWD` (required). `register_genome.sh` also takes `META_DB` and `BACKUP_DIR`.
