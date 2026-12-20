# Rice shattering rsIDs for the PAG34 poster

*18–20 December 2026. Written with Claude.*

The PAG34 poster uses two rice seed-shattering variants to show that one rsID can be followed across a pan-genome. This note records how the variants were chosen, where they sit in each genome, how that compares with the remapped EVA6 rsIDs on the Gramene Oryza site, and what still needs fixing.

The rsID tracks themselves are documented in [oryza_rice_rsid_eva6.md](skills/ensembl-vcf-variation-db/references/oryza_rice_rsid_eva6.md).

**Main result:** the positions were worked out from flanking sequence, without using the remapping pipeline. Every remapped rsID found on the public site was at exactly the predicted base, with the expected reference allele.

## The two genes

"Shattering1" can mean either of two rice genes, so check which one a paper is about.

| | *OsSh1* | *SH4* (*SHA1*) |
|---|---|---|
| Gene ID | Os03g0650000 / LOC_Os03g44710 | Os04g0670900 / LOC_Os04g57530 |
| Protein family | YABBY | trihelix |
| Strand (IRGSP-1.0) | + | − |
| Causal change, wild → domesticated | C → T, Leu24Phe (c.70) | G → T, Lys79Asn (c.237) |
| rsID | **rs352794423** | **rs5650168996** |
| Nipponbare position | 3:25,197,521 | 4:34,232,985 |
| Pan-gene | Os4530.POR.1.pan0009374 | not looked up |
| Paper for the causal change | Ishikawa 2022 | Lin 2007 |

- *SH4/SHA1* was cloned in rice. *Sh1* was cloned in **sorghum** (Lin 2012), and *OsSh1* is its rice ortholog.
- The *OsSh1* mutant in Lin 2012 was induced in the lab, so it has no natural rsID. The natural *OsSh1* SNP comes from Ishikawa 2022.
- Ishikawa 2022 reports the domesticated *OsSh1* allele in *indica* and *japonica* but not in circum-*aus*, which is why N22 and Natel Boro are on the poster.

## Positions by genome

Bases are on the forward strand. *SH4* is on the reverse strand, so A here is the domesticated T, and C is the wild G.

"Public site" is the variant table on oryza-ensembl.gramene.org (release 8), source `rsID_EVA6`, checked 20 December 2026.

| Genome | *OsSh1* rs352794423 | Public site | *SH4* rs5650168996 | Public site |
|---|---|---|---|---|
| Nipponbare | 3:25,197,521 T | match, T/C (EVA release track) | 4:34,232,985 A | listed as vcZ29KQ46, not the rsID |
| MH63 | 3:28,144,595 T | match, T/C | 4:35,985,061 A | match, A/C |
| IR8 | 3:27,384,613 T | match, T/C | 4:34,376,738 A | match, A/C |
| N22 (*aus*) | 3:27,687,027 **C** | match, C/T | 4:33,570,133 A | match, A/C |
| Natel Boro (*aus*) | 3:27,474,722 **C** | no rsID: chr 3 missing from the VCF | 4:33,998,738 A | match, A/C |
| *O. rufipogon* W1943 | 3:23,776,589 **C** | match, C/T | 4:29,268,556 **C** | match, C/A |
| ZS97 | 3:27,860,031 T | no rsID: no remapped VCF | 4:35,920,354 A | not checked |
| IR64 RS2 (release 9) | 3:27,384,159 T | site has RS1 only | 4:34,413,435 A | site has RS1 only |
| IR64 RS1 (release 8) | missing: assembly gap | none | 4:33,951,090 A | match, A/C |

Azucena also shows rs352794423 on the public site, at 3:27,153,152 T/C. That position was read from the site, not predicted first.

### Agreement with the example variants

Fifteen core DBs now use rs352794423 as their "Example variant" (`sample.variation_param`, read back 20 December; see [oryza_rice_rsid_eva6.md](skills/ensembl-vcf-variation-db/references/oryza_rice_rsid_eva6.md)). The reference base in each matches residue 24 of that genome's *OsSh1* protein:

| Reference base | Residue 24 | Genomes |
|---|---|---|
| T (domesticated) | Phe | IR8, MH63, Azucena, KitaakeX, Larha Mugad, Khao Yai Guang, Lima, Ketan Nangka, Chao Meo, Gobol Sail |
| C (wild) | Leu | *O. rufipogon, barthii, glumaepatula, meridionalis, punctata* |

The IR8, MH63, Azucena and *O. rufipogon* positions are the same as in the table above.

N22 is the only checked genome with rs352794423 at the right place whose example variant is something else (rs5636793180, 1:14832). If it were switched to `rs352794423;vf=3:27687027:C_T:rsID_EVA6`, the N22 Info page would link straight to the wild allele shown on the poster.

### Allele counts in Gramene Oryza release 9

- 26 of 28 *Oryza* genomes have an annotated *OsSh1*, one gene each. IR64 and *O. glaberrima* do not.
- Of those 26 genes, 17 carry the domesticated allele (Phe24) and 9 the wild allele (Leu24).
- The 9 are the two *aus* genomes and seven wild species: *O. rufipogon, nivara, barthii, glumaepatula, meridionalis, punctata, brachyantha*.
- Counting IR64 from its sequence, 18 of 20 *O. sativa* genomes carry the domesticated allele.

## How the positions were found

1. **Causal base in Nipponbare.** Taken from the papers, then checked against the IRGSP-1.0 sequence.
2. **rsID at that base.** EVA lookup by position, on assembly GCA_001433935.1:

   ```
   https://www.ebi.ac.uk/eva/webservices/identifiers/v1/clustered-variants?assemblyId=GCA_001433935.1&referenceName=AP014959.1&start=25197521&variantType=SNV
   https://www.ebi.ac.uk/eva/webservices/identifiers/v1/clustered-variants?assemblyId=GCA_001433935.1&referenceName=AP014960.1&start=34232985&variantType=SNV
   ```

3. **Same base in the other genomes.** 200 bp on each side was matched with `blast_search` (`target: genome`) on the GrameneOryza MCP server, or the base was read from the orthologous gene with `gene_sequence`. MH63 returned no BLAST hits at all, even for *SH4*, so it was done with `gene_sequence`.
4. **Comparison with the remapped rsIDs.** Variant table at each position, for example:

   ```
   https://oryza-ensembl.gramene.org/Oryza_sativamh63/Location/Variant_Table?r=3:28144565-28144625
   ```

## IR64: version 1 lacks *OsSh1*, version 2 lacks the gene model

| | RS1 (public site) | RS2 (release 9) |
|---|---|---|
| Gene to the left | OsIR64_03g0027490, ends 27,227,361 | OsIR64_03g0027440, ends 27,338,382 |
| Gene to the right | OsIR64_03g0027500, starts 27,254,148 | OsIR64_03g0027450, starts 27,437,822 |
| Distance between them | about 27 kb | about 99 kb |
| *OsSh1* sequence | not found in 3:27,200,000–27,290,000 | complete: all 186 residues match at 3:27,384,090–27,393,244 (+) |
| *OsSh1* gene model | none | none |

- RS1 has a run of 100 N at 3:27,249,903, inside that interval. The rest of RS1 was not searched.
- RS2 has no gene at all in the 99 kb. MH63 has seven genes in the matching stretch.
- Neighboring genes have the same lengths and order in RS1 and RS2, so the RS2 annotation may have been carried over from RS1. **This is an inference, not confirmed.**
- Until that stretch is annotated, rs352794423 would be intergenic in RS2 rather than missense, and a search from rsID to gene would miss IR64.

The poster therefore uses RS2 and labels the row "IR64 v2".

## To fix or follow up

**Public genome browser**

- [ ] **Remapped rsIDs can't be opened by name alone.** `?v=rs352794423` works in Nipponbare but gives "Could not find variation" in MH63 and N22. The page opens only with the `vf` part: `?v=rs352794423;vf=3:27687027:C_T:rsID_EVA6`. Visitors may think the rsID is missing. (Retested 20 December.) The "Example variant" links on each genome's Info page include `vf`, so they work; typed or searched rsIDs don't.
- [ ] **Nipponbare *SH4*:** rs5650168996 is not found. The same variant is listed as vcZ29KQ46.
- [ ] **Whole chromosomes missing from some remapped VCFs.** See "Data gaps found" in the rsID track notes. Natel Boro chr 3 was confirmed empty at this site.
- [ ] **ZS97 and PR106** have no remapped VCFs.
- [ ] **IR8 *SH4*:** rs5650168996 is called a 5′ UTR variant, not missense. The IR8 gene model probably differs.

**Release 9**

- [ ] Remap the rsIDs to IR64 RS2.
- [ ] Annotate the RS2 stretches that fill RS1 gaps, starting with 3:27,338,382–27,437,822.

**Gene search and MCP server**

- [ ] No rsIDs are loaded in the rice gene index (`oryza_v9`), so rs352794423 returns no genes there.
- [ ] PubMed 17216490 is linked to *OsSh1* (Os03g0650000), but the paper is about *SH4/SHA1*.

## What the poster shows

- **Figure 1:** both rsIDs in eight genomes, with position, allele and gene ID.
- **Figure 2:** mapping rates for 149 assemblies. *O. glaberrima* is grouped with cultivated rice. The poster's maize text reads: "The lower rate (~75%) likely reflects the highly repetitive, recently duplicated nature of the maize genome. Only 18.4 million rsIDs within or 1.5 kb of B73 genes (~23% of the set) were submitted to the pipeline, unlike the full variant sets used for other crops; thus, rates are not directly comparable." The crop table still lists all 79 million maize rsIDs, because the site hosts the full set.
- **Figure 3:** rs352794423 on the public site in MH63 (T/C) and N22 (C/T), then the gene in 26 genomes.
- **MCP panel:** *OsSh1* queries on the rice server, `data.gramene.org/mcp/oryza_v9`.

| Question | Answer | Tool |
|---|---|---|
| Which genomes annotate *OsSh1*? | 26 of 28 *Oryza* genomes, one gene each | `solr_search` on orthologs of Os03g0650000 |
| Which allele does each gene carry? | domesticated in 17, wild in 9 | `gene_sequence`, protein, residue 24 |
| Is it in IR64, with no gene model? | yes, chr 3 at 27.38 Mb, domesticated | `blast_search`, `target: genome` |
| Where is it most active? | panicle, after flowering (187 TPM/FPKM, one sample, E-MTAB-2037) | `expression_for_genes` |

### Check before printing

- [ ] Figure 2 rates were read off the charts on an earlier poster. Compare them with the source numbers, including the wild *Oryza* median (25%).
- [ ] Number of grape assemblies: 32 or 31.

## References

- Lin Z. et al. (2007) Origin of seed shattering in rice (*Oryza sativa* L.). *Planta* 226:11. [PubMed 17216490](https://pubmed.ncbi.nlm.nih.gov/17216490/)
- Lin Z. et al. (2012) Parallel domestication of the *Shattering1* genes in cereals. *Nat Genet* 44:720. [PubMed 22581231](https://pubmed.ncbi.nlm.nih.gov/22581231/)
- Ishikawa R. et al. (2022) A stepwise route to domesticate rice by controlling seed shattering and panicle shape. *PNAS* 119:e2121692119. [doi:10.1073/pnas.2121692119](https://doi.org/10.1073/pnas.2121692119)
