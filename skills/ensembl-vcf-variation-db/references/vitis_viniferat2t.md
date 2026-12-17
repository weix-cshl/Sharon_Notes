# Worked example: grape release 5, vitis_viniferat2t (Dec 2026)

- Core: `vitis_viniferat2t_core_5_116_5` (schema 116, ASM3070453v1 / GCA_030704535.1, 19 chromosomes `CP126648.1`..`CP126666.1`, synonyms `1`..`19`, `NC_081805.1`..)
- Variation: `vitis_viniferat2t_variation_5_108_5`, built from the ensembl-108 schema (schema_version 108, 585 attribs, 19 seq_regions)
- rsID VCF: https://ftp.ebi.ac.uk/pub/databases/eva/rs_releases/release_9/by_species/vitis_vinifera/ASM3070453v1/29760_GCA_030704535.1_current_ids.vcf.gz (419,342 rsIDs; merged_ids file is header-only)
- Core sample rows: `sample.variation_param = rs121485287;vf=2:19987892:G_A:EVA_R9`, `sample.variation_text = rs121485287` (about 3 kb from sample gene Vitis02g01473)
- VCF config source name: `EVA_R9`
- ensembl_metadata_subsite108: data_release unique key widened to include release_date; new row data_release_id 59 = (108, 5, 2026-12-10)
- Registered in release 59: organism 51716, assembly 48026 (57 assembly_sequence names), genome 745281, genome_database 918071 (core) / 918072 (variation), genome_variation EVA_R9 419342
- The user chose to keep the core named `_5_116_5`
