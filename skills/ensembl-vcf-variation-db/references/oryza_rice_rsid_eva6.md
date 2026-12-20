# Worked example: rice (oryza-ensembl.gramene.org) EVA6 rsID tracks, Dec 2026

The remapped EVA rsIDs for the Gramene Oryza site were turned into VCF tracks
on the live site (`/usr/local/ensembl-108`) and the dev site
(`/usr/local/ensembl-108ricedev`) on crestone. That meant 22 genomes got VCFs,
18 got new VCF-backed variation DBs, and all of them got sample rsIDs.

## Inputs

| Item | Value |
|---|---|
| Remapped VCFs | `/grid/ware/data_norepl/genomes/rsID_mapped_output/rice/output_vcfs/` (42 prefixes × 3 types) |
| File types | `<prefix>_numbered_merged.sorted.vcf.gz` (remapped rsIDs), `<prefix>_nra_variants_merged.sorted.vcf.gz` (novel reference allele), `<prefix>_unmapped_merged.sorted.vcf.gz` (**not copied**), each with `.tbi` |
| Web server | crestone. `/usr/local/ensembl-108/data_files` and `/usr/local/ensembl-108ricedev/data_files` both link to `/usr/local/vcf` |
| VCF layout | `/usr/local/vcf/<production_name>/<assembly_name>/<files>` (existing convention, e.g. `oryza_aus/OsN22RS2/`) |
| Site config | `<site>/gramene-live/gramene/conf/{ini-files,json}/`. The lowercase `oryza_*.ini` files are active; the `Oryza_*.ini` copies are old |
| Source name | `rsID_EVA6` (JSON `id` and `source_name`; `sample.variation_param` must end with `:rsID_EVA6`) |

## Prefix → production name → assembly

Production names come from `ENSEMBL_DATASETS` in the site's `SiteDefs.pm`.
Assembly names come from each genome's `https://oryza-ensembl.gramene.org/<Species>/Info/Index`
(`assembly: <a ...>NAME</a>`).

| VCF prefix | production_name | assembly |
|---|---|---|
| OsARC | oryza_sativa117425 | Os117425RS1 |
| OsCMeo | oryza_sativa132278 | Os132278RS1 |
| OsAzu | oryza_sativaazucena | AzucenaRS1 |
| OsKeNa | oryza_sativa128077 | Os128077RS1 |
| OsKYG | oryza_sativa127518 | Os127518RS1 |
| OsLima | oryza_sativa127564 | Os127564RS1 |
| OsGoSa | oryza_sativa132424 | Os132424RS1 |
| OsLiXu | oryza_sativa125827 | Os125827RS1 |
| OsLaMu | oryza_sativa125619 | Os125619RS1 |
| OsNaBo | oryza_sativa127652 | Os127652RS1 |
| OsIR64 | oryza_sativair64 | OsIR64RS1 (see the IR64 section) |
| OsMH63 | oryza_sativamh63 | MH63RS3 |
| Oryza_aus (N22) | oryza_aus | OsN22RS2 |
| Oryza_barthii | oryza_barthii | AGI_PacBio |
| Oryza_brachyantha / glaberrima / glumaepatula / meridionalis / punctata | oryza_\<name\> | AGI_PacBIO |
| Oryza_indicair8 | oryza_indicair8 | Rice_IR8_v1.7 |
| Oryza_rufipogon | oryza_rufipogon | OR_W1943 |
| Oryza_sativakitaake | oryza_sativakitaake | Osativa_Kitaake_v2.0 |

The 20 wild `O_*` prefixes (O_alta_CC, O_coarctata_KK, …) have no genome on the
site and were skipped. OsPr106 (oryza_sativa127742) and OsZS97 have no remapped VCFs.

## 1. Copy the VCFs

The numbered and nra_variants files, plus their `.tbi`, were copied: 88 files, 6.1 GB.

```bash
rsync -a --chmod=F644 ${p}_numbered_merged.sorted.vcf.gz{,.tbi} ${p}_nra_variants_merged.sorted.vcf.gz{,.tbi} \
  crestone:/usr/local/vcf/$sp/$asm/
```

Checked with `md5sum -c` on crestone. The old `Oryza_aus_*` files already
there (Jul 2025) differed from the newer local ones, so they were first renamed
to `*.bak_20261218`.

## 2. VCF config JSON (one per genome)

The template is `oryza_aus_vcf.json`. Only the **numbered** file is listed.
`chromosomes` is always 1–12, even where a remapped file is missing some
chromosomes (see the data gaps section).

```json
{
    "collections": [
        {
            "id": "rsID_EVA6",
            "source_name": "rsID_EVA6",
            "species": "oryza_sativa117425",
            "assembly": "Os117425RS1",
            "type": "local",
            "filename_template": "/oryza_sativa117425/Os117425RS1/OsARC_numbered_merged.sorted.vcf.gz",
            "use_as_source": 1,
            "use_seq_region_synonyms": 1,
            "chromosomes": ["1","2","3","4","5","6","7","8","9","10","11","12"],
            "strict_name_match": 0
        }
    ]
}
```

- **Live site:** 21 new `<species>_vcf.json` files (aus already had one).
- **ricedev:** the same 18 files were copied in. For `oryza_sativa117425` and
  `oryza_sativamh63`, the `rsID_EVA6` collection was added to the existing
  19K-RGP JSON (backup `*.bak_20261218`). IR64 was left out: ricedev has only
  `oryza_sativair64rs2`.
- **ricedev `oryza_sativa` (IRGSP-1.0):** the EVA release file itself was added
  as a collection, with no remapping:
  `/oryza_sativa/IRGSP-1.0/variation_genotype/4530_GCA_001433935.1_current_ids.vcf.gz`
  (`id`/`source_name` `rsID_EVA6`; no `use_vcf_consequences`, because the EVA VCF has no CSQ).
- **Check:** each collection was parsed and its file and `.tbi` checked for
  existence with Perl `JSON::PP`. crestone has no python3, and its
  `/usr/local/ensembl-108/htslib/tabix` fails with a missing `liblzma.so.5`.

## 3. Variation DBs (skill step 1)

Names follow `<production_name>_variation_9_108_<last number of core DB>vcf`.
A batch wrapper around `scripts/create_vardb.sh` was run on squam. Claude had
no cabot password and no SSH access to squam, so the user ran it.

| Variation DB | coord_systems | seq_regions |
|---|---|---|
| oryza_barthii_variation_9_108_4vcf | 2 | 3554 |
| oryza_brachyantha_variation_9_108_4vcf | 2 | 2721 |
| oryza_glaberrima_variation_9_108_4vcf | 2 | 3563 |
| oryza_glumaepatula_variation_9_108_4vcf | 2 | 3956 |
| oryza_indicair8_variation_9_108_1vcf | 3 | 81 |
| oryza_meridionalis_variation_9_108_4vcf | 2 | 4204 |
| oryza_punctata_variation_9_108_4vcf | 2 | 4315 |
| oryza_rufipogon_variation_9_108_11vcf | 2 | 3398 |
| oryza_sativa125619_variation_9_108_1vcf | 3 | 3983 |
| oryza_sativa127518_variation_9_108_1vcf | 3 | 4062 |
| oryza_sativa127564_variation_9_108_1vcf | 3 | 4192 |
| oryza_sativa127652_variation_9_108_1vcf | 3 | 3872 |
| oryza_sativa128077_variation_9_108_1vcf | 3 | 3857 |
| oryza_sativa132278_variation_9_108_1vcf | 3 | 3953 |
| oryza_sativa132424_variation_9_108_1vcf | 3 | 3965 |
| oryza_sativakitaake_variation_9_108_1vcf | 3 | 3867 |
| oryza_sativaazucena_variation_9_108_1vcf | 3 | 3870 |
| oryza_sativa125827_variation_9_108_1vcf | 3 | 5737 |

All of them have 64 tables and 585 attribs. The cores are the `_8_108_N` DBs
named in the ini files. azucena and 125827 already had `_variation_8_108_1` DBs
that are not VCF-backed, so new ones were made for them.

### ini edits

`DATABASE_VARIATION = <new DB>` was added under `DATABASE_CORE` (or replaced
an existing line) in the lowercase `<species>.ini`. Each file was first backed
up to `<species>.ini.bak_20261218`.

- **Live site** `/usr/local/ensembl-108/.../ini-files`: the first 16 genomes.
- **ricedev** `/usr/local/ensembl-108ricedev/.../ini-files`: those 16, plus
  azucena and 125827 switched from `_8_108_1`.

## 4. Sample rsIDs in the core (skill step 2)

The default sample is **rs352794423** (chr 3). Its position in each genome
comes from that genome's numbered VCF. Where it is absent, the nearest
biallelic SNP (not flagged ASMM/ALMM) to the site's example region
`1:8001-18000` was used, after checking that the position has a single record.

Status below was read back from every `oryza_*_core_*` DB on 2026-12-20
(`mysql -h cabot` from crestone, which logs in with `~/.my.cnf`).

| Core DB | sample.variation_param (in DB 2026-12-20) | How |
|---|---|---|
| oryza_indicair8_core_8_108_1 | rs352794423;vf=3:27384613:T_C:rsID_EVA6 | inserted 12-18 |
| oryza_meridionalis_core_8_108_4 | rs352794423;vf=3:28975331:C_T:rsID_EVA6 | inserted 12-18 |
| oryza_rufipogon_core_8_108_11 | rs352794423;vf=3:23776589:C_T:rsID_EVA6 | inserted 12-18 |
| oryza_sativakitaake_core_8_108_1 | rs352794423;vf=3:25890292:T_C:rsID_EVA6 | inserted 12-18 |
| oryza_sativa125619_core_8_108_1 | rs352794423;vf=3:27563860:T_C:rsID_EVA6 | inserted 12-18 |
| oryza_sativa127518_core_8_108_1 | rs352794423;vf=3:28539360:T_C:rsID_EVA6 | inserted 12-18 |
| oryza_sativa127564_core_8_108_1 | rs352794423;vf=3:27793009:T_C:rsID_EVA6 | inserted 12-18 |
| oryza_sativa128077_core_8_108_1 | rs352794423;vf=3:26226328:T_C:rsID_EVA6 | inserted 12-18 |
| oryza_sativa132278_core_8_108_1 | rs352794423;vf=3:26214433:T_C:rsID_EVA6 | inserted 12-18 |
| oryza_sativa132424_core_8_108_1 | rs352794423;vf=3:28081072:T_C:rsID_EVA6 | inserted 12-18 |
| oryza_sativa127652_core_8_108_1 | rs5458118684;vf=1:13007:C_G:rsID_EVA6 | inserted 12-18 (NaBo has no chr 3) |
| oryza_barthii_core_8_108_4 | rs352794423;vf=3:24500366:C_T:rsID_EVA6 | replaced 12-18 (was rs53170792) |
| oryza_glumaepatula_core_8_108_4 | rs352794423;vf=3:27841690:C_T:rsID_EVA6 | replaced 12-18 (was rs53170792) |
| oryza_punctata_core_8_108_4 | rs352794423;vf=3:29459914:C_T:rsID_EVA6 | replaced 12-18 (was rs53170792) |
| oryza_sativamh63_core_8_108_1 (live) | rs352794423;vf=3:28144595:T_C:rsID_EVA6 | replaced 12-20 (was Chr01_5725_C_T) |
| oryza_sativamh63_core_9_108_3vcf (ricedev) | rs352794423;vf=3:28144595:T_C:rsID_EVA6 | replaced 12-20 (was Chr01_5725_C_T;vdb=variation;vf=1:5725:C_T:19K-RGP) |
| oryza_sativaazucena_core_8_108_1 | rs352794423;vf=3:27153152:T_C:rsID_EVA6 | replaced 12-20 (was Chr01_465_A_T), see "Debug" below |
| oryza_sativa125827_core_8_108_1 | rs5636793597;vf=1:12999:A_T:rsID_EVA6 | replaced 12-20 (was Chr01_2791752_G_A; LiXu has no chr 3) |
| oryza_glaberrima_core_8_108_4 | rs5636793225;vf=1:41398:C_A:rsID_EVA6 | set outside these scripts; differs from the planned rs5458119574 1:12997 G_A |
| oryza_aus_core_8_108_2 and _9_108_2vcf | rs5636793180;vf=1:14832:C_A:rsID_EVA6 | set outside these scripts |
| **oryza_brachyantha_core_8_108_4** | **rs53170792 (old, unchanged)** | **still to do**: the add script skips cores that already have rows; needs a replace with rs5636793039;vf=1:47354:C_T:rsID_EVA6 |

`sample.variation_text` is the bare rsID in every case.

The MH63 rsID VCF is on MH63RS3. The MH63 replace script checked
`assembly.default` = `MH63RS3` in each core before writing, and both
the live and the ricedev core passed.

Lesson: an "add" (insert-if-missing) script reports SKIPPED for any core
that already has a sample. Those skips are easy to miss. When the old sample comes
from a retired variation DB, the result is a broken example link. Prefer
`--replace` (backup, then delete and insert in one transaction), and read the rows back afterwards.

To check one core:

```bash
mysql -h cabot -u weix -N -e "select meta_value from meta where meta_key='sample.variation_param'" <core_db>
```

## Debug: broken azucena example link (ricedev, 2026-12-20)

Symptom: `http://oryza-ensembl-dev.gramene.org/Oryza_sativaazucena/Variation/Explore?v=Chr01_465_A_T`
(the "Example variant" link on Info/Index) showed no variant. Apache returned 200 and
`logs/error.log` had no Perl error, so this was a data problem, not a code problem.

1. `logs/access.log` showed the link came from `/Oryza_sativaazucena/Info/Index`,
   and that link is built from the core meta `sample.variation_param`.
2. The ricedev `oryza_sativaazucena.ini` has `DATABASE_CORE = oryza_sativaazucena_core_8_108_1`
   and `DATABASE_VARIATION = oryza_sativaazucena_variation_9_108_1vcf`. The second was switched
   from `_variation_8_108_1` on 12-18.
3. The core still had `Chr01_465_A_T`, a variant from the retired `_variation_8_108_1`
   DB. The new DB reads only the rsID VCF, which has no record at 1:465.
   `sample_rsid_backup_20261218_212726.tsv` shows the 12-18 add script had found the old rows and skipped.
4. 125827 was in the same state (`Chr01_2791752_G_A`).

Fix: `replace_rice_sample_rsid_2more.sh` (ROWS = azucena rs352794423 3:27153152 T_C, and
125827 rs5636793597 1:12999 A_T). It was first run as a dry run and then with `--apply` on crestone in
`/usr/local/ensembl-108ricedev/`. Old rows are in `sample_rsid_replaced_backup_20261220_153607.sql`.
Both rsIDs were first confirmed in the numbered VCFs under `/usr/local/vcf/`.

Then restart so the site config is rebuilt from the DB. The `-r` flag deletes the cached config;
a plain restart can keep the old link. httpd runs as root, so this needs sudo:

```bash
sudo /usr/local/ensembl-108ricedev/ensembl-webcode/ctrl_scripts/restart_server -r
```

The batch script is `scripts/set_sample_rsid.sh` (TSV input, dry run by default,
`--apply`, and `--replace` to back up and swap existing rows).

## IR64: which assembly was the rsID VCF mapped to?

The live site has `oryza_sativair64` (OsIR64RS1). ricedev has
`oryza_sativair64rs2` (OsIR64RS2). Use `scripts/check_vcf_assembly.sh` to test
the VCF against both FASTAs:

- RS1: `/grid/ware/data_norepl/genomes/Rice/OsIR64RS1.RWKJ01.fa`
- RS2: `/grid/ware/data_norepl/genomes/Rice/new_T2T_IR64/OsIR64RS2Hifi.fa.zip`
  (FASTA names are `Chr01`…`Chr12`; the VCF uses `1`…`12`)

Result:

| Check | RS1 | RS2 |
|---|---|---|
| Max VCF pos ≤ chr length on every chr | yes | **no**: chr7 max 31,027,812 > RS2 chr7 length 30,970,915 |
| REF matches genome (3,000 SNPs sampled) | 3000/3000 (100%) | 702/3000 (23.4%, chance) |

**Conclusion:** the VCF was mapped against **RS1**. It is correct for the live
`oryza_sativair64/OsIR64RS1`. It cannot be used for ricedev's `oryza_sativair64rs2`
without remapping to RS2.

## Data gaps found

Some remapping runs produced no per-chromosome output, so some merged numbered
VCFs lack whole chromosomes:

| Prefix | Missing chromosomes |
|---|---|
| OsMH63 | 1, 6, 7, 10, 12 |
| OsLiXu | 3, 10, 12 |
| OsLima | 1, 6 |
| OsGoSa | 2, 4 |
| OsCMeo | 6 |
| OsKeNa | 12 |
| OsNaBo | 3 |

## Other things noticed

- `/usr/local/ensembl-108ricedev/gramene-ensembl-oge8` was renamed to
  `gramene-ensembl-oge9`, and the `gramene-live` link was repointed in the same
  command. Nothing else referred to the old path.
- On the live site, `oryza_aus_vcf.json` has a `3K_RGP_GATK4` collection
  pointing to `variation_genotype/N22.filter.genomewide.SNPs.withID.PlinkFormat.vcf.gz`,
  which does not exist (the folder has `Oryza_aus_20K*.rh.vcf.gz`). It was left as is.
- The sample `vf=` chromosome is whatever the VCF uses (`3`), not `Chr03`.
  The core must have that name or synonym; the script checks this.
- Not done yet: metadata registration (step 4) for the new
  variation DBs; brachyantha sample replace; Apache restarts (`restart_server -r`) on both sites.
- crestone's MySQL client logs in to cabot through `~/.my.cnf`, so DB scripts can run there
  as well as on squam.
