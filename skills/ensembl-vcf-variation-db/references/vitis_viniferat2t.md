# Worked example: vitis_viniferat2t, grape release 5 (Dec 2026)

| Item | Value |
|---|---|
| Core DB | `vitis_viniferat2t_core_5_116_5` (schema 116; the user chose to keep this name) |
| Variation DB | `vitis_viniferat2t_variation_5_108_5` (ensembl-108 schema, 64 tables, 585 attribs, 19 seq_regions) |
| Assembly | ASM3070453v1 / GCA_030704535.1, 19 chromosomes `CP126648.1`–`CP126666.1`, synonyms `1`–`19` and `NC_081805.1`… |
| EVA VCF | `https://ftp.ebi.ac.uk/pub/databases/eva/rs_releases/release_9/by_species/vitis_vinifera/ASM3070453v1/29760_GCA_030704535.1_current_ids.vcf.gz` (419,342 rsIDs; `merged_ids` is header-only) |
| VCF source name | `EVA_R9` |
| Core sample rows | `sample.variation_param = rs121485287;vf=2:19987892:G_A:EVA_R9`, `sample.variation_text = rs121485287` (about 3 kb from sample gene Vitis02g01473) |
| data_release | unique key widened to include release_date; id 59 = (108, 5, 2026-12-10); id 56 = (108, 5, 2025-03-03) is maize release 5 |
| Metadata IDs | organism 51716, assembly 48026 (57 assembly_sequence names), genome 745281, genome_database 918071 (core) / 918072 (variation), genome_variation EVA_R9 419342 |

## Commands (equivalent to what was run)

```bash
export MYSQL_PWD=...   # cabot password
S=~/.claude/skills/ensembl-vcf-variation-db/scripts
$S/create_vardb.sh vitis_viniferat2t_core_5_116_5 vitis_viniferat2t_variation_5_108_5 vitis_viniferat2t
$S/pick_rsid.sh <EVA current_ids URL> 2 19985000
mysql -h cabot -u weix vitis_viniferat2t_core_5_116_5 -e "insert into meta (species_id, meta_key, meta_value) values
  (1,'sample.variation_param','rs121485287;vf=2:19987892:G_A:EVA_R9'), (1,'sample.variation_text','rs121485287')"
$S/register_genome.sh 59 vitis_viniferat2t_core_5_116_5 vitis_viniferat2t_variation_5_108_5 EVA_R9 419342
```
