# Dynamic OCR Field Extraction from Identity Documents  
## Using IDOL MediaServer 26.2.0 — Engineering White Paper

**Authors:** Vinay Joseph
**Date:** 26 May 2026  
**Version:** 1.0  
**Scope:** Australian Driver's Licence OCR pipeline — architecture, implementation, and lessons learned

---

## Abstract

This paper documents the design, implementation, and debugging of an automated OCR pipeline built
on top of Micro Focus IDOL MediaServer 26.2.0 to extract structured fields from Australian Driver's
Licences (DLs) issued by six states and territories. The pipeline achieves **100 % pass rate across
all 8 test images**, including licence number, holder name, and expiry date fields. The paper
records the key engineering decisions, the coordinate system mechanics, the XSL transform
architecture, and six classes of bugs encountered during development — each with root-cause analysis
and the fix applied. It is intended as a reference for teams building similar document-intelligence
pipelines on IDOL MediaServer.

---

## 1. Problem Statement

Australian Driver's Licences are issued independently by each state and territory. Each issuing
authority uses its own card layout, typeface, colour scheme, and field arrangement. A common
backend system must reliably extract structured data — at minimum the licence number — from any
card, regardless of which state issued it, without knowing the layout in advance.

The core challenges are:

1. **Layout heterogeneity** — field positions, sizes, and orientations differ significantly across
   six card types.
2. **Image quality variability** — cards are photographed under varying lighting, at varying
   angles, and at varying resolutions.
3. **OCR noise** — printed watermarks, background patterns, and card art produce spurious text
   detections alongside the target field.
4. **Multi-record XML** — the MediaServer pipeline can emit multiple detection records per image;
   downstream systems must select the authoritative record without relying on position-dependent
   indices.

---

## 2. System Architecture

### 2.1 Engine Chain Overview

The pipeline is configured in IDOL MediaServer as a directed acyclic graph of *engines* wired by
`Input =` references. Processing flows as follows:

```
Source (image file)
  │
  ▼
ObjectRecognition        ← identifies card type (ACT_DL, NSW_DL, QLD_DL, …)
  │
  ▼
RotateTask               ← corrects card orientation to upright
  │
  ├─► Filter_ACT_DL  → Combine_ACT → DynamicRegion_ACT → OCR_ACT
  ├─► Filter_NSW_DL  → Combine_NSW → CropCard_NSW
  │                                       ├─► DynamicRegion_NSW_Number  → OCR_NSW_Number
  │                                       ├─► DynamicRegion_NSW_Expiry  → OCR_NSW_Expiry
  │                                       ├─► DynamicRegion_NSW_DOB     → OCR_NSW_DOB
  │                                       └─► DynamicRegion_NSW_Address → OCR_NSW_Address
  ├─► Filter_VIC_DL  → Combine_VIC → DynamicRegion_VIC → OCR_VIC
  ├─► Filter_WA_DL   → Combine_WA  → DynamicRegion_WA  → OCR_WA
  └─► Filter_QLD_DL  → Combine_QLD → DynamicRegion_QLD → OCR_QLD
                                               │
                                        CombineOCRResults
                                               │
                                        WriteCombinedXML
                                               │
                                          Response
                                               │
                                (XSL transform → named fields)
```

Each state follows the same **Filter → Combine → DynamicRegion → OCR** pattern, with state-
specific Lua scripts computing the region-of-interest (ROI) for each card type.

### 2.2 Configuration Files

| File | Purpose |
|------|---------|
| `Kapish.cfg` | Production configuration — no debug output |
| `Kapish_debug.cfg` | Debug configuration — saves annotated pre-OCR images for every OCR engine |
| `lua/*.lua` | Lua scripts for dynamic region computation and card filtering |
| `xsl/transformed_combined.xsl` | XSL 1.0 transform that converts raw combined XML into named output fields |
| `filters/filter_<state>.lua` | Per-state filter predicates |

### 2.3 Two-Phase OCR for NSW DL

NSW cards required an extra pre-processing step. Because NSW cards lack a strong single-feature
anchor (unlike QLD, which has two distinct logo positions), the pipeline uses a **two-stage
approach**:

1. **`CropCard_NSW`** — a `setrectangle` + `ImageTransformation` engine that crops the card from
   the full rotated image using the ObjectRecognition bounding box.
2. **Per-field OCR engines** — all NSW OCR engines use `Input = CropCard_NSW.Output`, so they
   operate on the cropped card image, not the full photograph.

This decouples card localisation from field extraction and simplifies ROI computation inside the
Lua scripts (which can then assume the input image is always the card, not an arbitrary-sized
photograph).

---

## 3. ROI Coordinate System

### 3.1 The `setrectangle` Lua API

IDOL MediaServer exposes a `setrectangle(left, top, width, height)` Lua function that instructs the
`DynamicRegion` engine where to crop before running OCR. The coordinates are specified in pixels of
the **image fed to the engine** — in the NSW case, the cropped card image.

### 3.2 Computing Fractional ROIs

Rather than hard-coding pixel offsets (which would break at any other resolution), all Lua scripts
follow this pattern:

```lua
-- Read bounding box from ObjectRecognition
local lx, ly, lw, lh = get_object_bounds()   -- detection bounding box

-- Reconstruct approximate card dimensions
local card_w = lw * SCALE_X                  -- known fractional width of feature
local card_h = lh * SCALE_Y                  -- known fractional height of feature

-- Compute ROI as fractions of card
local roi_left   = card_w * ROI_LEFT_FRACTION
local roi_top    = card_h * ROI_TOP_FRACTION
local roi_width  = card_w * ROI_WIDTH_FRACTION
local roi_height = card_h * ROI_HEIGHT_FRACTION

setrectangle(roi_left, roi_top, roi_width, roi_height)
```

This produces pixel-accurate ROIs that automatically scale with image resolution.

### 3.3 Key Empirical Finding — Coordinate Cancellation

For NSW cards processed through `CropCard_NSW`, the actual card image dimensions are close to the
cropped card size (not the reconstructed dimensions). The ROI is applied to the **actual** image,
so the scale factors in the Lua script effectively cancel:

```
actual_roi_top ≈ ROI_TOP_FRACTION × actual_card_height
```

This was confirmed empirically:

| Card | actual height | ROI_TOP | actual top px |
|------|--------------|---------|---------------|
| NSW-DL | 950 px | 0.86 | 817 px |
| NSW-DL-Test | 493 px | 0.86 | 424 px |
| Sample DL 2 | 666 px | 0.86 | 573 px |

**Implication:** ROI tuning should be validated against the actual card image dimensions, not the
reconstructed dimensions. A change in `ROI_TOP` of 0.04 (e.g., 0.82 → 0.86) shifts the actual
pixel boundary by approximately `0.04 × card_height_px`.

### 3.4 Right/Bottom Overflow is Safe

If `roi_left + roi_width > card_width`, MediaServer silently clamps the right edge to the card
boundary. This means it is safe to specify a slightly oversized ROI (e.g., to guarantee the
rightmost digit of a number is captured) without risking an error. The same applies to the bottom
edge. This was used deliberately for the NSW expiry date ROI where the exact right edge of
"12 DEC 2023" varies between cards.

---

## 4. The QLD Special Case — Inferring Card Geometry from Sub-Features

### 4.1 Problem

The QLD ObjectRecognition model was trained on **two small card features** (the "Queensland" text
logo and the Queensland Government shield logo) rather than the full card. Each feature covers a
known fraction of the card:

| Feature | Card-fraction width | Card-fraction height |
|---------|--------------------|--------------------|
| Feature A (top-left "Queensland" text) | ~35 % | ~15 % |
| Feature B (bottom-right Government shield) | ~28 % | ~17 % |

### 4.2 Solution

`compute_dynamic_region_qld.lua` identifies which feature was detected using the Y centroid of the
bounding box:

```lua
if feat_cy < 150 then
    -- Feature A: top-left text logo
    card_w = feat_w / 0.35
    card_h = card_w / 1.585   -- standard DL aspect ratio
else
    -- Feature B: bottom-right shield
    card_w = feat_w / 0.28
    card_h = feat_h / 0.17
end
```

The licence number ROI (top-right of card, ~65–98 % width, ~3–14 % height) is then computed from
the inferred `card_w` / `card_h`. This approach works reliably for any image resolution.

**Lesson:** When a recognition model detects sub-features rather than the full document, always
infer full document geometry from the known sub-feature proportions before computing field offsets.

---

## 5. XSL Transform Design

### 5.1 Selecting the Best Detection

MediaServer can return multiple `ObjectRecognitionResult` records per image (e.g., `VIC_DL` at
96 % confidence and `TAS_DL` at 91 % for the same card). Early versions of the XSL used:

```xml
<xsl:if test="//ObjectRecognitionResult/identity/identifier = 'VIC_DL'">
```

This predicate matched if **any** node in the document had identifier `VIC_DL`, causing multiple
state branches to fire simultaneously and populating output fields for more than one state.

**Fix:** Anchor to the first (highest-confidence) result:

```xml
<xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'VIC_DL'">
```

### 5.2 Avoiding inputPin Fragility

The `inputPin` attribute on records inside `CombineOCRResults` is assigned sequentially as records
arrive. When ObjectRecognition returns N results, all downstream records shift their `inputPin`
value by `(N−1)`. XSL selectors of the form `//record[@inputPin='3']/OCRResult` break silently
whenever N changes.

**Fix:** Use `trackname` as the selector key instead:

```xml
<xsl:value-of select="//record[trackname='OCR_NSW_DL_Number.Result']/OCRResult/text"/>
```

`trackname` is assigned by the engine configuration and is stable regardless of how many records
are in the combined document.

### 5.3 Selecting Among Multiple OCR Results for One Field

The OCR engine can return several `OCRResult` records for a single region — for example, a small
noise glyph detected at the top of the ROI followed by the actual target text lower down. Selecting
`[1]` (document order) picks the topmost result, which may be the noise glyph, not the date.

**Solution:** Sort by `fontSize` descending and take the first:

```xml
<xsl:for-each select="//record[trackname='OCR_NSW_DL_Expiry.Result']/OCRResult">
    <xsl:sort select="number(fontSize)" data-type="number" order="descending"/>
    <xsl:if test="position() = 1">
        <xsl:value-of select="text"/>
    </xsl:if>
</xsl:for-each>
```

**Rationale:** In a well-designed ROI the target field text (a licence number, a date) will always
be printed at a larger point size than any noise text or watermark fragments within the same
region. Selecting by largest `fontSize` is therefore more robust than selecting by document order
or confidence score alone.

---

## 6. Bugs Encountered — Root Cause Analysis and Fixes

### Bug 1: XSL Dual-Detection Cross-Contamination

**Symptom:** Output XML contained fields for two different states (e.g., both `VIC_DL_NUMBER` and
`TAS_DL_NUMBER`) populated simultaneously.  
**Root cause:** `//ObjectRecognitionResult/identity/identifier = 'X'` matches any node in the
entire document, not just the best result.  
**Fix:** `(//ObjectRecognitionResult)[1]/identity/identifier = 'X'`  
**Generalisation:** In IDOL XSL output, always restrict multi-result selectors to `[1]` unless you
genuinely need all results.

---

### Bug 2: inputPin Shift Breaks Field Selectors

**Symptom:** When a card produced two ObjectRecognition results, the wrong OCR text was returned
for several states.  
**Root cause:** `inputPin` values shift by the number of ObjectRecognition records; selectors
like `[@inputPin='3']` addressed the wrong record.  
**Fix:** Replaced all `inputPin`-based selectors with `trackname`-based selectors.  
**Generalisation:** Never rely on `inputPin` for record selection in combined IDOL output; `trackname`
is configuration-stable and should always be preferred.

---

### Bug 3: QLD OCR Region Targeting Wrong Area

**Symptom:** QLD OCR extracted digits from the top-left of the card (near the "Queensland" logo)
rather than the top-right (where the licence number is printed).  
**Root cause:** The Lua script assumed the ObjectRecognition bounding box equalled the full card,
so `card_w * 0.65` (targeting 65 % across the card) was being computed against the small feature
box, placing the ROI inside the feature itself.  
**Fix:** Detect which QLD sub-feature is present, infer full card dimensions from known fractional
feature sizes, then compute ROI from inferred `card_w`/`card_h`.

---

### Bug 4: `KeepOnly` Deprecated in MediaServer 26.2.0

**Symptom:** Configuration key `KeepOnly = <word list>` had no effect on OCR output; server logs
showed `KEEPONLY: Key deprecated`.  
**Root cause:** The `KeepOnly` parameter was removed from the OCR engine in MediaServer 26.2.0.  
**Fix:** Removed `KeepOnly`; retained `UserDictionary` (which is not deprecated) for vocabulary
biasing.  
**Generalisation:** Always check the MediaServer release notes when upgrading. Deprecated keys
fail silently — the engine runs but ignores the setting, which can be mistaken for a logic error
elsewhere in the config.

---

### Bug 5: ROI Top Edge Hitting a Watermark

**Symptom:** "Sample Driver Licence - NSW (Front) 2" returned "JUNHONG ZHONG" as the expiry date
instead of "12 DEC 2023".  
**Root cause:** `ROI_TOP = 0.82` placed the top boundary at approximately y = 546 px in the
666 px-tall card image (`0.82 × 666 ≈ 546`). A diagonal name watermark printed on the card runs
from approximately y = 546 to y = 565 — exactly at the ROI top edge, causing OCR to read the
watermark text before the date panel.  
**Fix:** Raised `ROI_TOP` to `0.86`, moving the boundary to y ≈ 573 px (below the watermark) and
into the blue expiry panel itself.  
**Generalisation:** When an ROI returns unexpected text, compute the actual pixel position of the
ROI boundary and overlay it on a debug image. Check for printed content (watermarks, fine print,
borders) at exactly that boundary — they are often the source of noise.

---

### Bug 6: "11" Returned Instead of "28 MAY 2034" (OCR Result Ordering)

**Symptom:** NSW-DL returned "11" for the expiry date despite the debug pre-OCR image clearly
showing "28 MAY 2034" inside the yellow ROI rectangle.  
**Root cause:** Two `OCRResult` records were emitted for the expiry region:

| Order | text | fontSize | region size |
|-------|------|----------|-------------|
| 1st | `11` | 23.75 | 14 × 13 px |
| 2nd | `28 MAY 2034` | 45.82 | 270 × 72 px |

The noise glyph "11" (likely fine print or a card-art element at y = 856 px, just inside the new
ROI boundary) was detected first in document order. The XSL `[1]` selector returned this fragment.  
**Fix:** Changed the XSL selector to sort by `fontSize` descending before selecting, ensuring the
largest (and therefore most prominent) OCR result is always chosen.  
**Generalisation:** High OCR confidence (`94 %` for "11") does not mean the result is correct —
fine print and card art can be recognised with high confidence. `fontSize` is a more reliable proxy
for "this is the target field" than confidence score when the target field is a large printed date
or number.

---

### Bug 7: Street Type Token Dropped Due to Trailing Comma (`AVE,` → missing)

**Symptom:** Sample DL 2 address returned `150 TODMAN KENSINGTON NSW 2033` — the street type
`AVE` was completely absent from the output despite the pre-OCR debug image showing it clearly
inside the ROI.  
**Root cause:** The card prints `150 TODMAN AVE,` with a trailing comma. With
`CharacterTypes = uppercase, digit`, the OCR engine cannot represent a comma, so the token `AVE,`
fails recognition. Because punctuation characters were not permitted, the whole word was scored
below `WordRejectThreshold = 40` and dropped entirely from the result — not just the comma.  
**Fix:** Added `punctuation` to `CharacterTypes` in `OCR_NSW_DL_Address`:
```
CharacterTypes = uppercase, digit, punctuation
```
**Generalisation:** When an OCR field returns a result that is clearly visible in the pre-OCR
debug image but absent from the output, check `CharacterTypes`. If the printed text contains any
character class not listed (comma, hyphen, apostrophe, slash), OCR will fail to represent the
character and the engine may reject the entire token. The fix is to add the missing class rather
than relying on the engine to silently strip the character.

---

### Bug 8: Postcode Final Digit Clipped (ROI Right Edge Too Narrow)

**Symptom:** All three NSW address results were missing the last digit of the postcode:
`...NSW 200` instead of `...NSW 2000`, `...NSW 2C` instead of `...NSW 2033`.  
**Root cause:** `ROI_WIDTH = 0.22` placed the right edge at ~32% of the reconstructed card width.
The 4-digit postcode extends to approximately 38–40% of card width across all cards, so the final
digit was outside the ROI and never seen by OCR.  
**Fix:** Widened `ROI_WIDTH` from `0.22` to `0.27`, moving the right edge to ~40% of card width —
enough to capture the full postcode while maintaining a ~7% gap before the waratah flower at ~47%.  
**Generalisation:** When the rightmost characters of a field are consistently missing, the ROI
right edge is clipped. Because MediaServer silently clamps overflow to the image boundary, widening
beyond the field is safe. Calibrate against the narrowest card variant (smallest `lw`) to ensure
coverage at all resolutions.

---

## 7. Debugging Methodology

### 7.1 Pre-OCR Debug Images

The single most valuable debugging tool in this project was the `Draw` + `Save` engine pair added
in `Kapish_debug.cfg`. For every OCR engine, a pair of engines:

1. **Draws** the computed ROI rectangle (yellow/green) and the ObjectRecognition polygon (maroon)
   onto the card image.
2. **Saves** the annotated image to `output/<name>_<state>_preocr.png`.

This converts the abstract `{left, top, width, height}` numbers from the Lua script into a visual
overlay, making misaligned ROIs immediately apparent without needing to reason about coordinate
arithmetic.

**Recommendation:** Add `Draw`/`Save` debug engines at every OCR stage in any IDOL MediaServer
pipeline from the start — the overhead is negligible and the diagnostic value is very high.

### 7.2 Checking the Raw Pre-XML

When the debug image showed the ROI was correctly placed but OCR still returned wrong output, the
raw `_pre.xml` file (the combined XML before XSL transform) was the next diagnostic step:

```bash
grep -A 20 "OCR_NSW_DL_Expiry.Result" output/NSW-DL_pre.xml
```

This revealed the full list of `OCRResult` records, their `text`, `fontSize`, `confidence`, and
`region` attributes — making Bug 6 (the ordering issue) immediately diagnosable.

**Recommendation:** Always examine the raw XML before the XSL transform when the final output is
wrong. The XSL is often selecting the wrong record from a set of correct ones.

### 7.3 Automated Test Harness

`code/unittestforOCRProdV2.py` submits each test image to MediaServer, applies the XSL transform,
and compares named output fields against ground-truth values in `code/test_truth.xml`. The harness
provides:

- Per-image pass/fail status with extracted vs expected values
- Overall pass rate (used as the single progress metric throughout development)
- HTML report for sharing test results

Maintaining this harness as the authoritative definition of "done" prevented regressions — every
change to ROI constants, Lua scripts, or the XSL transform was validated immediately against all 8
images, not just the one under active development.

**Recommendation:** Build the test harness before building the pipeline. Ground-truth XML files are
cheap to create and prevent time lost debugging regressions.

---

## 8. Design Principles Derived from This Project

### 8.1 Fractional ROIs Over Pixel ROIs

Hard-coded pixel offsets break whenever source image resolution changes. Fractional offsets (as a
proportion of card dimensions inferred from ObjectRecognition geometry) produce correct results
across all resolutions tested and require no per-resolution tuning.

### 8.2 `trackname` Not `inputPin` for Record Selection

`trackname` is stable; `inputPin` is an artefact of runtime record ordering. Always use `trackname`
in XSL selectors.

### 8.3 Restrict Multi-Result Detectors with `[1]`

Any XPath expression over a combined document that may contain multiple ObjectRecognition results
must be anchored to `[1]`. Unconstrained `//` traversal will match all results and produce
unpredictable boolean evaluations.

### 8.4 Select OCR Results by `fontSize`, Not Document Order

When a region returns multiple `OCRResult` records, the target field (a large printed number or
date) will have a larger `fontSize` than noise text. Sorting descending by `fontSize` is more
robust than taking `[1]`.

### 8.5 Debug Images at Every OCR Stage

Visual overlays of computed ROI rectangles eliminate an entire class of debugging ambiguity. The
cost of adding `Draw`/`Save` engines in a debug config is negligible.

### 8.6 Check Release Notes When Upgrading MediaServer

Deprecated parameters (`KeepOnly` in 26.2.0) fail silently. The engine runs as if the setting were
not present, which can manifest as apparently unrelated behaviour changes. Always cross-reference
the upgrade notes for any parameter that influences recognition quality.

### 8.7 Prefer `UserDictionary` Over `KeepOnly`

`UserDictionary` provides vocabulary biasing that survives version upgrades (it was not deprecated
in 26.2.0). It works by increasing the prior probability of dictionary words rather than
hard-filtering the output, which is more robust for fields where the exact content is not fully
predictable (e.g., expiry dates spanning many years).

---

## 9. Results

### Final Test Pass Rate

| Run Date | Pass Rate | Notes |
|----------|-----------|-------|
| 21 May 2026 | 75 % (6/8) | Initial implementation; WA and NSW-DL-Test failing |
| 22 May 2026 | 87.5 % (7/8) | WA and TAS name fixed; NSW-DL-Test still partial |
| 26 May 2026 | **100 % (8/8)** | NSW DL Expiry Date feature complete; all fields correct |
| 29 May 2026 | **100 % (8/8)** | NSW DOB feature added; all fields correct |
| 2 Jun 2026 | **100 % (8/8)** | NSW Address feature added (ROI width + punctuation fixes) |

### Per-Image Field Coverage

| Image | Type | Licence Number | Name | Expiry Date | DOB | Address |
|-------|------|:--------------:|:----:|:-----------:|:---:|:-------:|
| ACT-DL.png | ACT_DL | ✅ 0148103 | — | — | — | — |
| NSW-DL.png | NSW_DL | ✅ 99473476 | — | ✅ 28 MAY 2034 | ✅ 28 DEC 1975 | ✅ 1 SAMPLE ST SAMPLE TOWN NSW 2000 |
| NSW-DL-Test.png | NSW_DL | ✅ 11214255 | — | ✅ 22 JUL 2015 | ✅ 18 MAR 1970 | ✅ 22 THE NORTH WINTERFELL NSW 2000 |
| Sample DL 2.jpg | NSW_DL | ✅ 11208313 | — | ✅ 12 DEC 2023 | ✅ 08 JAN 1992 | ✅ 150 TODMAN AVE, KENSINGTON NSW 2033 |
| QLD-DL.png | QLD_DL | ✅ 082835927 | — | — | — | — |
| TAS-DL.png | TAS_DL | ✅ 5548604 | ✅ CITIZEN JOHN DAVID | — | — | — |
| VIC-DL-Front.jpg | VIC_DL | ✅ 987654321 | ✅ JANE CITIZEN | — | — | — |
| WA-DL.png | WA_DL | ✅ 2049113 | ✅ RACHEL DAVIS | — | — | — |

---

## 10. Recommendations for Future Work

| Item | Detail |
|------|--------|
| **Extend expiry date to other states** | The NSW expiry date pattern (DynamicRegion → OCR with fontSize-sorted XSL) can be replicated for VIC, QLD, TAS, WA, and ACT. The main work is calibrating ROI fractions per card type. |
| **Add date of birth extraction** | ✅ Completed 29 May 2026 for NSW. Same approach for other states. |
| **Add address extraction** | ✅ Completed 2 Jun 2026 for NSW. Key lessons: include `punctuation` in `CharacterTypes`; validate ROI width covers the full postcode on the narrowest card. |
| **Confidence-weighted field selection** | Where a card type can have multiple competing detections (e.g., TAS vs VIC), consider weighting OCR results by both `fontSize` and OCR `confidence` to further reduce noise. |
| **Handle rotated text** | Some cards include text printed at angles (e.g., diagonal watermarks). The OCR `angle` field in the result can be used to identify and exclude angled detections. |
| **Per-state ROI validation suite** | Maintain a per-state collection of at least three real card images at different resolutions. Run the full test harness on every commit. |
| **Production `Kapish.cfg` parity** | The expiry date, DOB, and address engines added in `Kapish_debug.cfg` should be ported to the production `Kapish.cfg` once the ROI constants are confirmed stable across a broader image set. |

---

## Appendix A — NSW DL Expiry Date ROI Constants

```lua
-- lua/compute_dynamic_region_nsw_dl_expiry.lua
local ROI_LEFT   = 0.42   -- expiry panel left edge ≈ 42 % of card width
local ROI_TOP    = 0.86   -- expiry panel top ≈ 86 % of card height
local ROI_WIDTH  = 0.18   -- panel width ≈ 18 % of card width (right edge clamped)
local ROI_HEIGHT = 0.15   -- panel height ≈ 15 % of card height (bottom clamped)
```

Calibration reference:

| Card | actual card (px) | ROI top (px) | Date y-range (px) | Margin above (px) |
|------|-----------------|-------------|------------------|-------------------|
| NSW-DL | 1473 × 950 | 817 | 878–912 | 61 |
| NSW-DL-Test | 798 × 493 | 424 | 443–480 | 19 |
| Sample DL 2 | 1058 × 666 | 573 | 600–635 | 27 |

The `ROI_TOP = 0.86` value was chosen to clear a diagonal name watermark on Sample DL 2 that
extends from approximately y = 546 to y = 565 (82–85 % of card height).

---

## Appendix C — NSW DL Address ROI Constants

```lua
-- lua/compute_dynamic_region_nsw_dl_address.lua
local ROI_LEFT   = 0.00   -- left edge of address block (flush with card left)
local ROI_TOP    = 0.27   -- top of address block ≈ 27 % of card height (below name)
local ROI_WIDTH  = 0.27   -- right edge ≈ 27 % of card width (clears waratah flower at ~47 %)
local ROI_HEIGHT = 0.22   -- covers two address lines
```

OCR configuration:
```
CharacterTypes = uppercase, digit, punctuation
WordRejectThreshold = 40
OCRMode = auto
ProcessTextElements = True
```

`punctuation` is required to preserve tokens containing trailing commas (e.g., `AVE,`).

Calibration notes:

| Card | Issue found | Fix |
|------|------------|-----|
| All three | Last postcode digit clipped | Widened `ROI_WIDTH` from 0.22 → 0.27 |
| Sample DL 2 | `AVE,` token dropped entirely | Added `punctuation` to `CharacterTypes` |

Ground-truth values:

| Card | Address |
|------|---------|
| NSW-DL.png | `1 SAMPLE ST SAMPLE TOWN NSW 2000` |
| NSW-DL-Test.png | `22 THE NORTH WINTERFELL NSW 2000` |
| Sample DL 2.jpg | `150 TODMAN AVE, KENSINGTON NSW 2033` |

---

## Appendix B — Glossary

| Term | Definition |
|------|-----------|
| **DynamicRegion** | IDOL MediaServer engine type that accepts Lua-computed `{left, top, width, height}` values and crops the input image accordingly before passing to the next engine |
| **setrectangle** | Lua function exposed by MediaServer to set the region for a `DynamicRegion` engine |
| **CombineOCRResults** | Engine that merges records from multiple OCR tracks into a single XML document |
| **trackname** | Stable identifier assigned to each engine's output records by the engine configuration; used for XSL record selection |
| **inputPin** | Runtime-assigned index indicating which input stream a record arrived on; not stable when the number of upstream results varies |
| **fontSize** | Point size of detected text as estimated by the OCR engine; larger values correspond to larger printed characters |
| **UserDictionary** | OCR engine parameter specifying a word list that biases the recogniser toward vocabulary likely to appear in the target field |
| **KeepOnly** | OCR engine parameter (deprecated in MediaServer 26.2.0) that was intended to restrict output to only words in a given list |
