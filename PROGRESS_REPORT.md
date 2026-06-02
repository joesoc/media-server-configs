# MediaServer OCR Pipeline — Progress Report
**Date:** 21 May 2026  
**MediaServer Version:** 26.2.0  
**Repository:** `git@github.com:joesoc/media-server-configs.git` (branch: `main`, commit: `e0cb5b6`)

---

## Overview

This project builds an automated OCR pipeline on top of IDOL MediaServer 26.2.0 to extract
**licence number fields from Australian Driver's Licences (DLs)** for the following states and
territories:

| State | Identifier | Status |
|-------|-----------|--------|
| Australian Capital Territory | `ACT_DL` | ✅ Passing |
| New South Wales | `NSW_DL` | ✅ Passing (number, expiry, DOB, address) |
| Queensland | `QLD_DL` | ✅ Passing |
| Tasmania | `TAS_DL` | ✅ Passing |
| Victoria | `VIC_DL` | ✅ Passing (front face) |
| Western Australia | `WA_DL` | ⚠️ No output (under investigation) |

The pipeline is invoked via **`Kapish.cfg`** (production) and **`Kapish_debug.cfg`** (debug, with
pre-OCR region overlays saved as images).

---

## Architecture

### Engine Chain (`Kapish.cfg`)

```
Source
  └─► ObjectRecognition          (identifies card type: ACT_DL, NSW_DL, QLD_DL, …)
        └─► RotateTask            (corrects card orientation)
              ├─► Filter_ACT_DL  ─► Combine_ACT  ─► DynamicRegion_ACT_DL_Number  ─► OCR_ACT_DL_Number
              ├─► Filter_NSW_DL  ─► Combine_NSW  ─► DynamicRegion_NSW_DL_Number  ─► OCR_NSW_DL_Number
              ├─► Filter_VIC_DL  ─► Combine_VIC  ─► DynamicRegion_VIC_DL_Number  ─► OCR_VIC_DL_Number
              ├─► Filter_WA_DL   ─► Combine_WA   ─► DynamicRegion_WA_DL_Licence_Number ─► OCR_WA_DL_Licence_Number
              └─► Filter_QLD_DL  ─► Combine_QLD  ─► DynamicRegion_QLD_DL_Number  ─► OCR_QLD_DL_Number
                                                                          │
                                                              CombineOCRResults
                                                                          │
                                                              WriteCombinedXML  ─► Response
```

**Engine sequence in `Kapish.cfg` (Engine0–Engine25):**

| # | Engine |
|---|--------|
| 0 | Source |
| 1 | ObjectRecognition |
| 2 | RotateTask |
| 3 | Filter_ACT_DL |
| 4 | Filter_NSW_DL |
| 5 | Filter_VIC_DL |
| 6 | Combine_ACT |
| 7 | Combine_NSW |
| 8 | Combine_VIC |
| 9 | DynamicRegion_ACT_DL_Number |
| 10 | OCR_ACT_DL_Number |
| 11 | DynamicRegion_NSW_DL_Number |
| 12 | OCR_NSW_DL_Number |
| 13 | DynamicRegion_VIC_DL_Number |
| 14 | OCR_VIC_DL_Number |
| 15 | Filter_WA_DL |
| 16 | Combine_WA_DL |
| 17 | DynamicRegion_WA_DL_Licence_Number |
| 18 | OCR_WA_DL_Licence_Number |
| 19 | Filter_QLD_DL |
| 20 | Combine_QLD |
| 21 | DynamicRegion_QLD_DL_Number |
| 22 | OCR_QLD_DL_Number |
| 23 | CombineOCRResults |
| 24 | WriteCombinedXML |
| 25 | Response |

### Pattern Per State

Each state follows the same structural pattern:

1. **Filter** (`filters/filter_<state>_dl.lua`) — passes only records whose
   `ObjectRecognitionResult.identity.identifier` matches the target state.
2. **Combine** — joins the rotated image (`RotateTask.Output`) with the filtered
   ObjectRecognition result, producing a single record that carries both image and detection
   metadata.
3. **DynamicRegion / `setrectangle`** — calls a Lua script (`compute_dynamic_region_<state>.lua`)
   that reads the ObjectRecognition bounding-box geometry and returns one or more `{left, top,
   width, height}` ROI rectangles targeting the licence number field.
4. **OCR** — runs the IDOL OCR engine on the computed region (`CharacterTypes = digit`,
   `OCRMode = document`).

### Output

- **`CombineOCRResults`** — merges all per-state OCR records with the ObjectRecognition result
  into a single XML record.
- **`WriteCombinedXML`** — writes the combined record to `output/<filename>.xml`.
- **`xsl/transformed_combined.xsl`** — post-processing XSL that transforms the raw combined XML
  into named fields (`LICENSE_TYPE`, `LICENSE_CONFIDENCE`, `ACT_DL_NUMBER`, `NSW_DL_NUMBER`, etc.)
  for downstream indexing.

---

## Lua Region-Computation Scripts

| Script | Notes |
|--------|-------|
| `compute_dynamic_region_act.lua` | Uses ObjectRecognition boundary directly (model trained on full card) |
| `compute_dynamic_region_nsw.lua` | Multi-pass: wide anchor scan, then narrow number extraction |
| `compute_dynamic_region_vic.lua` | ObjectRecognition boundary ≈ full card; licence number at top-right |
| `compute_dynamic_region_tas.lua` | ObjectRecognition boundary ≈ full card; licence number at top-right |
| `compute_dynamic_region_wa_dl_licence_number.lua` | ObjectRecognition boundary ≈ full card |
| `compute_dynamic_region_qld.lua` | **Special case** — see QLD section below |

### QLD Special Case

The QLD ObjectRecognition model detects **two sub-card features** rather than the full card:

- **Feature A** — top-left "Queensland" text logo (approx x: 0–35 %, y: 0–15 % of card)
- **Feature B** — bottom-right Queensland Government logo (approx x: 69–97 %, y: 74–91 % of card)

`compute_dynamic_region_qld.lua` (v2) identifies which feature is present using the Y centroid of
the bounding box:

- If `feat_cy < 150` → **Feature A** (top-left text): infer full card as
  `card_width = feat_width / 0.35`, `card_height = card_width / 1.585`
- Else → **Feature B** (bottom-right logo): infer full card from
  `card_width = feat_width / 0.28`, `card_height = feat_height / 0.17`

The licence number ROI is then computed at **x: 65–98 %, y: 3–14 %** of the inferred full card.

---

## Bugs Fixed

### 1. XSL Dual-Detection Cross-Contamination

**Problem:** When ObjectRecognition returned more than one result for a single image (e.g., both
`VIC_DL` at 96 % and `TAS_DL` at 91 %), the XSL `<xsl:if>` conditions using
`//ObjectRecognitionResult/identity/identifier = 'X'` matched *any* node in the document, causing
output fields for *multiple* states to be populated simultaneously.

**Fix:** Changed all conditions to `(//ObjectRecognitionResult)[1]/identity/identifier = 'X'`,
restricting the test to the highest-confidence (first) detection only.

### 2. inputPin Shift With Multiple ObjectRecognition Results

**Problem:** With N ObjectRecognition results, the `inputPin` attribute on downstream OCR records
inside `CombineOCRResults` shifted by `(N−1)`, making `inputPin`-based XSL selectors
non-deterministic.

**Fix:** Replaced all `//record[@inputPin='N']/OCRResult/text` selectors with
`//record[trackname='OCR_<STATE>_<FIELD>.Result']/OCRResult/text`, which is immune to input-pin
reordering.

### 3. QLD OCR Region Targeting Wrong Area

**Problem:** The original `compute_dynamic_region_qld.lua` assumed the ObjectRecognition boundary
equalled the full card and computed the OCR region as a fraction of that (small) feature box.
This placed the ROI in the top-left corner of the card (near the detected "Queensland" logo
feature) rather than at the top-right where the licence number is printed.

**Fix:** Rewrote the script (v2) to detect which of the two QLD features is present, infer the
full card dimensions from the known fractional size of each feature, and then correctly target the
top-right licence number region.

---

## Debug Configuration (`Kapish_debug.cfg`)

`Kapish_debug.cfg` extends the production chain with additional `Draw` and `Save` engines that
annotate and save pre-OCR region images for each state:

```
DynamicRegion_<STATE>_DL_Number
  └─► Draw_PreOCR_<STATE>   (overlays green OCR ROI + maroon ObjectRecognition polygon)
        └─► SavePreOCR_<STATE>  → output/debug/<filename>_<state>_pre_ocr.png
              └─► OCR_<STATE>_DL_Number
```

The `draw/draw_<state>_dl.lua` scripts render:
- **Green box** — the computed OCR region (from `DynamicRegion`)
- **Maroon polygon** — the raw ObjectRecognition detection boundary
- **OCR result text** — overlaid below the green box after OCR runs

---

## Test Results (latest run — 21 May 2026)

Test harness: `code/unittestforOCRProdV2.py`

| Image | Type | Expected | Extracted | Result |
|-------|------|----------|-----------|--------|
| ACT-DL.png | ACT_DL | 0148103 | 0148103 | ✅ PASS |
| NSW-DL.png | NSW_DL | 99473476 | 99473476 | ✅ PASS |
| NSW-DL-Test.png | NSW_DL | 11214255 | 1474 | ❌ FAIL |
| Sample Driver Licence - NSW (Front) 2.jpg | NSW_DL | 11208313 | 11208313 | ✅ PASS |
| QLD-DL.png | QLD_DL | 082835927 | 082835927 | ✅ PASS |
| TAS-DL.png | TAS_DL | 5548604 | 5548604 | ✅ PASS |
| VIC-DL-Front.jpg | VIC_DL | 987654321 | 987654321 | ✅ PASS |
| VIC-DL-Back.png | — | — | — | ⚠️ NO OUTPUT |
| WA-DL.png | WA_DL | — | — | ⚠️ NO OUTPUT |

---

## Known Issues / Outstanding Work

| Item | Detail |
|------|--------|
| **VIC-DL-Back.png — NO OUTPUT** | Back face of the VIC card is not recognised (expected — the model is trained on the front face only). |
| **TAS/QLD dual-detection confidence overlap** | ObjectRecognition occasionally returns a secondary low-confidence result for an adjacent state. The XSL `[1]` fix suppresses cross-contamination, but the secondary detection still travels through all filter chains, adding minor processing overhead. |

---

## NSW DL Expiry Date Feature (branch: `feature/NSW-DL-Expiry`)

**Completed:** 26 May 2026  
**Branch:** `feature/NSW-DL-Expiry`  
**Result:** All 3 NSW DL expiry-date test images passing (100 %)

### What Was Added

| Artefact | Purpose |
|----------|---------|
| `lua/compute_dynamic_region_nsw_dl_expiry.lua` | Computes the OCR ROI for the NSW DL expiry-date panel using the same setrectangle approach as the licence-number scripts |
| `[DynamicRegion_NSW_DL_Expiry]` in `Kapish_debug.cfg` | Calls the Lua script to produce the expiry-date region |
| `[Draw_PreOCR_NSW_DL_Expiry]` / `[SavePreOCR_NSW_DL_Expiry]` | Debug engines — save annotated pre-OCR image to `output/<name>_NSW_Expiry_preocr.png` |
| `[OCR_NSW_DL_Expiry]` in `Kapish_debug.cfg` | OCR engine targeting the dynamic region; uses `CharacterTypes = uppercase, digit` and `UserDictionary = /data/ocr/enDates.txt` |
| `data/ocr/enDates.txt` | Date vocabulary (month abbreviations, day numbers, years 1980–2050) mounted at `/data/ocr/` in the container |
| `NSW_DL_EXPIRY` field in `xsl/transformed_combined.xsl` | Extracts the expiry date from the combined XML into a named output field |
| `FieldSpec('NSW_DL_EXPIRY', ...)` in `code/unittestforOCRProdV2.py` | Wires the new field into the automated test harness |
| `<expiry_date>` entries in `code/test_truth.xml` | Ground-truth values for all three NSW DL test images |

### ROI Design

The expiry-date panel sits in the **bottom-right** of the NSW DL card.  
`compute_dynamic_region_nsw_dl_expiry.lua` uses the ObjectRecognition bounding-box geometry to
reconstruct card dimensions and then addresses the panel with fractional offsets:

```lua
local ROI_LEFT   = 0.42   -- panel starts ~42 % across the card
local ROI_TOP    = 0.86   -- panel starts ~86 % down the card
local ROI_WIDTH  = 0.18   -- panel spans ~18 % of card width
local ROI_HEIGHT = 0.15   -- panel spans ~15 % of card height (overflows → clamped)
```

`ROI_TOP = 0.86` was chosen to clear the diagonal "Junhong ZHONG" watermark text printed above
the expiry panel on at least one sample card (watermark top ≈ 82–84 % of card height for that
image).

### Bugs Encountered and Fixed

#### 1. `KeepOnly` deprecated in MediaServer 26.2.0
`KeepOnly = <word list>` was removed from the OCR engine in this version; the server logs
`KEEPONLY: Key deprecated` and ignores the setting.  
**Fix:** Removed `KeepOnly`; retained only `UserDictionary`.

#### 2. "Junhong ZHONG" watermark noise (Sample DL 2)
With `ROI_TOP = 0.82` the top of the OCR region landed at approximately y = 546 px (82 % × 666 px
card height), exactly where a diagonal name watermark is printed on the sample card. OCR read the
watermark instead of the date.  
**Fix:** Raised `ROI_TOP` to `0.86` (top ≈ y = 573 px), clearing the watermark.

#### 3. "22 JUL 2015" bottom clipped (NSW-DL-Test)
`ROI_HEIGHT = 0.10` gave a region too shallow to capture the descenders of the date text.  
**Fix:** Extended to `ROI_HEIGHT = 0.15`.

#### 4. "12 DEC 2023" right edge clipped (Sample DL 2)
`ROI_WIDTH = 0.14` left the right digit of the date outside the region.  
**Fix:** Widened to `ROI_WIDTH = 0.18` (right edge overflows and is clamped by MediaServer).

#### 5. Truth XML used full month name ("22 JULY 2015")
NSW DL cards print three-letter month abbreviations; the truth file had the full name.  
**Fix:** Corrected to `22 JUL 2015` in `code/test_truth.xml`.

#### 6. OCR returns "11" noise fragment before "28 MAY 2034" (NSW-DL)
With `ROI_TOP = 0.86`, MediaServer's OCR engine returned **two** `OCRResult` records for the
NSW-DL image:

| # | text | fontSize | region |
|---|------|----------|--------|
| 1 | `11` | 23.75 | (1314, 856) 14×13 px |
| 2 | `28 MAY 2034` | 45.82 | (1156, 878) 270×72 px |

The original XSL used `(//record[...]/OCRResult/text)[1]`, which always picks record #1 ("11").  
**Root cause:** A tiny noise glyph at y = 856 (just inside the ROI, above the date line) is
detected as "11" by OCR before the date text proper.  
**Fix:** Changed the XSL to sort `OCRResult` nodes by `fontSize` descending and take the first:

```xml
<xsl:for-each select="//record[trackname='OCR_NSW_DL_Expiry.Result']/OCRResult">
    <xsl:sort select="number(fontSize)" data-type="number" order="descending"/>
    <xsl:if test="position() = 1">
        <xsl:value-of select="text"/>
    </xsl:if>
</xsl:for-each>
```

The large expiry-date text (fontSize ≈ 45) always outranks any noise fragment, making selection
robust across all three test cards.

### Test Results (26 May 2026 — branch `feature/NSW-DL-Expiry`)

| Image | Type | Number | Expiry | Result |
|-------|------|--------|--------|--------|
| ACT-DL.png | ACT_DL | 0148103 ✓ | — | ✅ PASS |
| NSW-DL.png | NSW_DL | 99473476 ✓ | 28 MAY 2034 ✓ | ✅ PASS |
| NSW-DL-Test.png | NSW_DL | 11214255 ✓ | 22 JUL 2015 ✓ | ✅ PASS |
| Sample DL 2.jpg | NSW_DL | 11208313 ✓ | 12 DEC 2023 ✓ | ✅ PASS |
| QLD-DL.png | QLD_DL | 082835927 ✓ | — | ✅ PASS |
| TAS-DL.png | TAS_DL | 5548604 ✓ | — | ✅ PASS |
| VIC-DL-Front.jpg | VIC_DL | 987654321 ✓ | — | ✅ PASS |
| WA-DL.png | WA_DL | 2049113 ✓ | — | ✅ PASS |

**Pass rate: 8 / 8 (100 %)**

---

## Git History

| Commit | Message |
|--------|---------|
| `4b68dd2` | All 3 NSW DL Expiry Date tests passing (100%) |

---

## NSW DL Name Feature (branch: `feature/nsw-dl-name`)

**Completed:** 2 June 2026  
**Branch:** `feature/nsw-dl-name`  
**Result:** All 3 NSW DL name test images passing (100 %)

### What Was Added

| Artefact | Purpose |
|----------|---------|
| `lua/compute_dynamic_region_nsw_dl_name.lua` | Computes the OCR ROI for the NSW DL name field (below the yellow banner, left half of card) |
| `[DynamicRegion_NSW_DL_Name]` in `Kapish_debug.cfg` | Calls the Lua script to produce the name region |
| `[Draw_PreOCR_NSW_DL_Name]` / `[SavePreOCR_NSW_DL_Name]` | Debug engines — save annotated pre-OCR image to `output/<name>_NSW_Name_preocr.png` |
| `[OCR_NSW_DL_Name]` in `Kapish_debug.cfg` | OCR engine targeting the dynamic region |
| `NSW_DL_NAME` field in `xsl/transformed_combined.xsl` | Extracts the name from the combined XML into a named output field |
| `FieldSpec('NSW_DL_NAME', ...)` in `code/unittestforOCRProdV2.py` | Wires the new field into the automated test harness |
| `<person_name>` entries in `code/test_truth.xml` | Ground-truth name values for all three NSW DL test images |

### ROI Design

The cardholder name sits immediately below the yellow "Driver Licence / New South Wales" banner,
left half of the card. `compute_dynamic_region_nsw_dl_name.lua` uses the same reconstructed card
geometry as the other NSW scripts (`CARD_W_FACTOR = 3.80`, `CARD_H_FACTOR = 6.00`) and targets:

```lua
local ROI_LEFT   = 0.00   -- flush with left edge
local ROI_TOP    = 0.18   -- just below the banner (~19 % of card height)
local ROI_WIDTH  = 0.27   -- wide enough for long names; clears Card Number panel on right
local ROI_HEIGHT = 0.10   -- single name line with headroom
```

### Bugs Encountered and Fixed

#### 1. `CharacterTypes` restriction silently rejected all results on NSW-DL.png

**Problem:** Setting `CharacterTypes = uppercase, lowercase` in `[OCR_NSW_DL_Name]` caused the
OCR engine to produce **zero output records** for `NSW-DL.png`. The engine started and stopped
normally (confirmed in the engine log) but emitted no `OCRResult` nodes, leaving `<NSW_DL_NAME/>`
empty in the combined XML. The other two NSW cards (`NSW-DL-Test.png`, `Sample DL 2.jpg`) passed
because their lighter backgrounds yielded higher per-character OCR confidence.

**Root cause:** On the bold black text over the grey background of `NSW-DL.png`, the OCR engine's
per-character confidence scores were borderline. The `CharacterTypes` filter rejects any word
where detected characters don't cleanly match the permitted types; combined with
`WordRejectThreshold = 40`, every word in the name ROI was silently dropped.

**Fix:**
- Removed `CharacterTypes` entirely (all character types accepted — consistent with VIC/WA name OCR config).
- Lowered `WordRejectThreshold` from `40` to `20`.

#### 2. XSL `fontSize` filter blocked all NSW name results

**Problem:** The initial XSL for `NSW_DL_NAME` included `[fontSize > 12]` to filter out
banner-fringe artefacts. The name ROI on `NSW-DL.png` is tightly bounded, so the engine only
returned very few (or zero after the `CharacterTypes` fix propagated) records, and the `fontSize`
guard further narrowed results unnecessarily.

**Fix:** Removed the `[fontSize > 12]` predicate from the `NSW_DL_NAME` XSL selector. The ROI is
small enough that banner noise is not a concern.

### Test Results (2 June 2026 — branch `feature/nsw-dl-name`)

| Image | Type | Number | Expiry | DOB | Address | Name | Result |
|-------|------|--------|--------|-----|---------|------|--------|
| ACT-DL.png | ACT_DL | 0148103 ✓ | — | — | — | — | ✅ PASS |
| NSW-DL.png | NSW_DL | 99473476 ✓ | 28 MAY 2034 ✓ | 28 DEC 1975 ✓ | 1 SAMPLE ST… ✓ | JACK MCCRAW ✓ | ✅ PASS |
| NSW-DL-Test.png | NSW_DL | 11214255 ✓ | 22 JUL 2015 ✓ | 18 MAR 1970 ✓ | 22 THE NORTH… ✓ | Daenerys TARGARYEN ✓ | ✅ PASS |
| Sample DL 2.jpg | NSW_DL | 11208313 ✓ | 12 DEC 2023 ✓ | 08 JAN 1992 ✓ | 150 TODMAN… ✓ | Junhong ZHONG ✓ | ✅ PASS |
| QLD-DL.png | QLD_DL | 082835927 ✓ | — | — | — | — | ✅ PASS |
| TAS-DL.png | TAS_DL | 5548604 ✓ | — | — | — | CITIZEN JOHN DAVID ✓ | ✅ PASS |
| VIC-DL-Front.jpg | VIC_DL | 987654321 ✓ | — | — | — | JANE CITIZEN ✓ | ✅ PASS |
| WA-DL.png | WA_DL | 2049113 ✓ | — | — | — | RACHEL DAVIS ✓ | ✅ PASS |

**Pass rate: 8 / 8 (100 %)**

---

## Git History

| Commit | Message |
|--------|---------|
| `4b68dd2` | All 3 NSW DL Expiry Date tests passing (100%) |
| `59ee508` | 2 out of 3 test cases are now passing for NSW DL Expiry Date |
| `e8da127` | 1 out of 3 tests for NSW DL Expiry Date passing |
| `413708b` | TAS name fixed |
| `2e8ebec` | NSW DL number passing |
| `4162893` | Add .gitignore to exclude backup files |
| `e0cb5b6` | QLD and VIC Passing for DL Number |
| `87418b4` | Fix NSW OCR: use digit-only CharacterTypes to ignore Licence No label |
| `c3d228a` | Add pre-OCR debug images showing ROI rectangle before OCR runs |
| `0949f4a` | Add README with project description and structure |
| `13319b9` | Initial commit |
