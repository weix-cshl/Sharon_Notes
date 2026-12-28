# PAG34 poster production workflow

How the PAG34 rice shattering poster was built, revised, turned into PowerPoint and exported for print, with Claude, from 15 to 24 December 2026. The science behind it (rsIDs, positions, IR64, MCP queries) is in [Rice shattering rsIDs for PAG34 poster](Rice%20shattering%20rsIDs%20for%20PAG34%20poster.md). Reusable scripts are in [poster_tools/](poster_tools/).

## What exists

| Item | Where | Notes |
|---|---|---|
| Poster, editable design | Claude Design artifact "PAG34 poster: rice shattering example" | 3264 × 4416 px page = 34 × 46 in at 96 px/in |
| Earlier poster, sorghum example | Claude Design artifact "PAG34 poster: Bridging crop pan-genomes" | not changed after 17 December |
| Slides | Claude Slides artifact "Bridging crop pan-genomes: PAG34 slides" | made from the earlier poster |
| Print files | `PAG34 rice shattering poster 34x46in.pdf` and `… 300dpi.tif` | sent in chat, 24 December |
| Editable PowerPoint | `PAG34 rice shattering poster.pptx` | one 34 × 46 in slide; also in the Claude project "rsIDs remapping QC" |
| Authorship guideline | Claude doc "Poster authorship guideline" | draft, 22 December |

## 1. Content first, then layout

1. **Pick a bridging example that people know.** Seed shattering works because the causal alleles are published, and the trait is easy to explain: wild rice drops its ripe seed, cultivated rice keeps it.
2. **Pin the causal alleles to papers.** *OsSh1* Leu24Phe (Ishikawa et al. 2022, *PNAS*) and *SH4* Lys79Asn (Lin et al. 2007, *Planta*). Find the rsID at each position in the reference (EVA).
3. **Predict each position in the other genomes before looking.** Then check against the remapped rsID tracks on the site. Every checked position matched (see the rice notes).
4. **Query the MCP server for the same gene.** Questions that worked well on a poster: which genomes annotate the gene, which allele each carries, whether an unannotated assembly has the sequence (BLAST), and where the gene is expressed.

## 2. Building the poster

- The poster is one HTML page in a Claude Design artifact, written by a Python script (`build_rice.py` in the Claude workspace; not in this repo because it holds artifact-specific picture IDs).
- Figures 1, 2 and 4 are SVG drawn by the script, so they stay sharp at any size.
- **Fit check after every change.** The page is a fixed 4416 px tall. After each edit, render it headless (Playwright) and print each section's top and height; the last section must end at or before 4416. Most review rounds needed 50–300 px saved somewhere.
- Ways to win space that did not hurt the content, in the order they were used:
  - put two big numbers side by side instead of stacked;
  - widen a text column so it wraps into fewer lines, and let the figure beside it shrink (an SVG's height scales with its width);
  - shorten a sentence by a few words to drop a line;
  - trim table row padding (9 → 6 px) and panel padding;
  - keep the smallest text at about 26–28 px (20–21 pt), never smaller.
- **Keep hand edits.** Before each update, read the live artifact and compare it with the script's last output. Differences in SVG tags only (`<line></line>` vs `<line/>`) are formatting; anything else is a hand edit and goes into the script first. Two hand edits were merged this way: the maize paragraph wording and removing an author.

## 3. Review round, 22 December

| Suggestion | What was done |
|---|---|
| Introduce seed shattering as the example trait | Added "Example trait: seed shattering" to the opening section |
| Say that *SH4* is a shattering gene | Gene labels now read *SH4, Shattering 4* and *OsSh1, Shattering 1* |
| Show expression data in the MCP panel | Bar chart from `expression_for_genes`, one Nipponbare experiment (E-MTAB-2037), so the values are comparable |
| References wrap awkwardly | Two columns, bold numbers, funding on one line below |
| Number block runs into the figure below | "4.1 million" and "102" side by side |
| Editable PowerPoint | Built from the poster (section 4) |
| Authorship on posters | Draft guideline doc; Marcela removed from the PAG34 list, her paper still cited |
| MCP use case: two accessions, one interval | Tested; result placed under Figure 4 because it is a sorghum result |

Lesson: a sorghum result was first put in the rice MCP table and confused readers. Keep each result next to the figure for the same crop, and name the server it came from.

## 4. Editable PowerPoint from the HTML poster

Script: [poster_tools/html_to_pptx_extract.py](poster_tools/html_to_pptx_extract.py) then [poster_tools/html_to_pptx_build.js](poster_tools/html_to_pptx_build.js).

1. The extractor opens the poster in headless Chromium and records, in page coordinates:
   - every text block, as runs with bold, italic, colour, size, superscript and underline;
   - every coloured background and border, as rectangles;
   - every SVG and picture, saved as a PNG at 2× resolution.
2. The builder (pptxgenjs) places these on one 34 × 46 in slide: shapes first, then pictures, then text boxes. Pixels become inches by dividing by 96; font size in pt is px × 0.75.
3. Run `zip -d file.pptx '*/'` afterwards to remove folder entries, then check it with the pptx skill's `validate.py`.

Details that mattered:
- **Line spacing:** use exact spacing in points (line-height × font size × 0.75). A spacing multiple renders much looser in PowerPoint and LibreOffice.
- **Text box width:** add 5–8% slack, because Arial (used in the .pptx) is a little wider than IBM Plex Sans (used on the poster).
- **Inline-block letters** (the highlighted allele in the sequence rows) must be treated as inline runs with underline, or they become separate boxes that overlap.
- **Superscripts:** give them the paragraph's base size and the superscript flag; using their already-small size makes them tiny.
- **Whitespace-only text nodes between inline elements** must be kept, or words run together ("28Oryza").

Figures stay pictures in the .pptx. Text, tables and layout are editable.

## 5. Export for print (300 dpi)

Script: [poster_tools/export_print.py](poster_tools/export_print.py).

```
python3 export_print.py poster.html "PAG34 rice shattering poster 34x46in" 34 46 300
```

- **PDF:** Chromium prints the page at exactly 34 × 46 in, with text and SVG figures as vector and fonts embedded. This is the file to send to the print shop.
- **TIFF:** 10,200 × 13,800 px, rendered from the PDF with `pdftoppm -r 300`, LZW compressed (about 19 MB). Do not take it as a browser screenshot at 3.125× scale: that came back with the bottom of the poster unpainted.
- **Picture check:** the script prints each picture's effective dpi (pixel width ÷ printed width in inches). On 24 December only the author photo was below 300 dpi (about 144).

## 6. Screenshots that print sharp

The two Figure 3 panels (the rsID page in MH63 and in N22) were screenshots at about 130–140 dpi. They were replaced with the page's own content as text:

1. Open the live Variation page, for example `https://oryza-ensembl.gramene.org/Oryza_sativamh63/Variation/Explore?v=rs352794423;vf=3:28144595:T_C:rsID_EVA6`.
2. Run [poster_tools/inline_panel.js](poster_tools/inline_panel.js) on the page heading and `.summary_panel`. It returns about 6 kB of HTML with inline styles.
3. On the poster, place it in a framed box with `overflow:hidden`, at a fixed width (630 px) with `white-space:nowrap`, scaled with CSS `zoom` to fill the frame.

Two fixes were needed: empty rows collapse their floated labels onto one line (delete empty rows), and the yellow consequence bar needs an explicit width and height. The caption changed from "Cropped from Gramene Oryza" to "From Gramene Oryza pages".

## 7. Getting files to GitHub

Claude could not push to this repo: the push returned 403 because the Claude GitHub App has no access to `weix-cshl/Sharon_Notes`. Notes were sent as files and uploaded by hand. To let Claude push, an organization admin installs the Claude GitHub App for this repo, or GitHub is reconnected in Claude's connector settings.

## Open items

- [ ] Confirm the expression unit (the MCP server says TPM/FPKM; the poster says TPM) in Expression Atlas for E-MTAB-2037.
- [ ] Figure 2 rates were read off earlier charts; compare with the source numbers.
- [ ] Grape assemblies: 32 or 31.
- [ ] Rebuild the .pptx if it is to be the master copy: it still has the old Figure 3 screenshots.
- [ ] A sharper author photo, if one exists.

*28 December 2026. Written with Claude.*
