# media-server-configs

Configuration files for an IDOL MediaServer 26.2 pipeline that performs OCR-based
extraction of fields from Australian driver's licences (6 states/territories).

## Supported states

| State | Fields extracted |
|-------|-----------------|
| ACT | Licence number |
| NSW | Licence number, expiry date, date of birth, address |
| QLD | Licence number |
| TAS | Licence number, name |
| VIC | Licence number, name |
| WA | Licence number, name |

## Pipeline architecture

```
Source image
  │
  ▼
ObjectRecognition          Detects licence type (ACT_DL, NSW_DL, …) using the
  │                        trained Documents database. SIM2 geometry makes
  │                        detection rotation-invariant.
  ▼
RotateTask                 Straightens the image to upright using the detected
  │                        boundary polygon.
  ├──► Filter_ACT_DL  ──► DynamicRegion ──► OCR (number)
  ├──► Filter_NSW_DL  ──► DynamicRegion ──► CropCard ──► OCR (number, expiry, DOB, address)
  ├──► Filter_QLD_DL  ──► DynamicRegion ──► OCR (number)
  ├──► Filter_TAS_DL  ──► DynamicRegion ──► OCR (number, name)
  ├──► Filter_VIC_DL  ──► DynamicRegion ──► OCR (number, name)
  └──► Filter_WA_DL   ──► DynamicRegion ──► OCR (number, name)
         │
         ▼  (only the matching state's filter fires)
  CombineOCRResults_STATE  Primary input = Filter_STATE_DL.Output (gates firing).
         │                 Secondaries = ObjectRecognition.Result + OCR results.
         ▼
  WriteCombinedXML_STATE   Applies transformed_combined.xsl → structured XML.
                           Output: output/{stem}_{STATE}_combined.xml
```

Each Filter engine passes records only when ObjectRecognition identified the
matching state, so exactly **one** `CombineOCRResults_STATE` fires per image and
exactly **one** `_{STATE}_combined.xml` is written.

`ObjectRecognition.Result` is kept as a secondary Combine input (not primary) so
the XSL can access `//ObjectRecognitionResult` for `LICENSE_TYPE` and
`LICENSE_CONFIDENCE` without losing the OCR tracknames needed by state-specific
field selectors.

## Configs

| File | Purpose |
|------|---------|
| `Kapish.cfg` | Production pipeline |
| `Kapish_debug.cfg` | Debug variant — additionally writes per-state annotated PNG overlays showing the computed OCR region on each card (`output/{stem}_{STATE}_preocr.png`), and saves the pre-XSLT raw XML (`output/{stem}_{STATE}_pre.xml`) |

## Output XML fields

All states produce:

```xml
<document>
  <reference>…</reference>       <!-- session UUID -->
  <DRETITLE>…</DRETITLE>         <!-- identifier + licence number -->
  <SOURCE>…</SOURCE>             <!-- source image path -->
  <FILENAME>…</FILENAME>         <!-- source filename -->
  <LICENSE_TYPE>NSW_DL</LICENSE_TYPE>
  <LICENSE_CONFIDENCE>99</LICENSE_CONFIDENCE>
  <!-- state-specific fields follow -->
</document>
```

State-specific fields:

| State | Fields |
|-------|--------|
| ACT | `ACT_DL_NUMBER`, `ACT_CONFIDENCE` |
| NSW | `NSW_DL_NUMBER`, `NSW_CONFIDENCE`, `NSW_DL_EXPIRY`, `NSW_DL_DOB`, `NSW_DL_ADDRESS` |
| QLD | `QLD_DL_NUMBER`, `QLD_CONFIDENCE` |
| TAS | `TAS_DL_NUMBER`, `TAS_DL_NAME`, `TAS_CONFIDENCE` |
| VIC | `VIC_DL_NUMBER`, `VIC_DL_NAME`, `VIC_CONFIDENCE` |
| WA | `WA_DL_NUMBER`, `WA_DL_NAME`, `WA_CONFIDENCE` |

## NSW card pre-processing

NSW images go through an extra crop step before OCR:

1. `DynamicRegion_NSW_DL_Card` — computes the card boundary from the SIM2 polygon
2. `CropCard_NSW` — crops to just the card face (removes background)
3. Number, Expiry, and DOB OCR all run on the cropped card coordinates

This improves OCR accuracy by removing irrelevant background regions and
normalising the coordinate system for the ROI Lua scripts.

## Key engineering decisions

### Filter as Combine primary (gating)
Using `Filter_STATE_DL.Output` as the Combine primary means the engine only fires
when that filter passes a record. Using `ObjectRecognition.Result` as primary
would fire all six Combines for every image, producing six spurious XML files.

### ObjectRecognition as secondary (not primary)
Making ObjectRecognition a secondary Combine input preserves the OCR engine
tracknames (`OCR_NSW_DL_Number.Result`, etc.) as sub-records, which the XSL
selects by trackname. When OCR is primary the records merge into the top-level
trackname and become inaccessible by their original name.

### ROI coordinates are relative to the Combine primary's image
Each DynamicRegion Lua script computes coordinates relative to the image carried
in its input record. ACT/QLD/TAS/VIC/WA scripts use `Filter_STATE_DL.Output`
(which carries the rotated full image). NSW scripts use `CropCard_NSW.Output`
(the cropped card) — coordinates must therefore be expressed within the card
frame, not the full image frame.

### NSW Expiry and DOB — fontSize sort
The NSW expiry and DOB regions sometimes return multiple OCR candidates. The date
line has a significantly larger font than any noise fragment. The XSL sorts
`OCRResult` elements by `fontSize` descending and selects `position() = 1` to
reliably pick the date text for both `NSW_DL_EXPIRY` and `NSW_DL_DOB`.

### NSW DOB ROI
The DOB field sits in the lower-left of the cropped card image. The ROI constants
calibrated across all three NSW card variants are:
`ROI_LEFT=0.00, ROI_TOP=0.86, ROI_WIDTH=0.41, ROI_HEIGHT=0.15`.
The width of 0.41 stays just below the expiry panel boundary (`ROI_LEFT=0.42`)
while covering the full date text on the narrowest card variant.

### NSW Address ROI
The address field (street line + suburb/state/postcode line) sits in the upper-left
body of the cropped card, below the holder name and above the Licence No. row.
ROI constants calibrated across all three NSW card variants:
`ROI_LEFT=0.00, ROI_TOP=0.27, ROI_WIDTH=0.27, ROI_HEIGHT=0.22`.
The width of 0.27 (~40% of reconstructed card) captures the full 4-digit postcode
while staying well clear of the waratah flower centred around ~47–50% of card width.
OCR settings use `OCRMode=auto`, `ProcessTextElements=True`, and
`CharacterTypes = uppercase, digit, punctuation`. The `punctuation` type is required
because some cards print street types with a trailing comma (e.g. `AVE,`); without
it the comma causes the entire token to fall below `WordRejectThreshold` and be
dropped from the result.

### QLD number normalisation
QLD licence numbers are stored with spaces in some formats ("082 835 927") but
the reference data has no spaces ("082835927"). The XSL strips spaces using
`translate(text, ' ', '')` before writing `QLD_DL_NUMBER`.

## Structure

```
configurations/
├── Kapish.cfg
├── Kapish_debug.cfg
├── PROGRESS_REPORT.md           # Per-field pass-rate tracking
├── WHITE_PAPER.md               # Engineering white paper
├── lua/
│   ├── compute_dynamic_region_act.lua
│   ├── compute_dynamic_region_nsw_on_card.lua
│   ├── compute_dynamic_region_nsw_dl_expiry.lua
│   ├── compute_dynamic_region_nsw_dl_dob.lua
│   ├── compute_dynamic_region_nsw_dl_address.lua
│   ├── compute_dynamic_region_qld.lua
│   ├── compute_dynamic_region_tas.lua
│   ├── compute_dynamic_region_tas_dl_name.lua
│   ├── compute_dynamic_region_vic.lua
│   ├── compute_dynamic_region_vic_dl_name.lua
│   ├── compute_dynamic_region_wa_dl_licence_number.lua
│   ├── compute_dynamic_region_wa_dl_name.lua
│   ├── crop_card_nsw.lua
│   ├── filters/
│   │   ├── filter_act_dl.lua
│   │   ├── filter_nsw_dl.lua
│   │   ├── filter_qld_dl.lua
│   │   ├── filter_tas_dl.lua
│   │   ├── filter_vic_dl.lua
│   │   └── filter_wa_dl.lua
│   └── draw/
│       ├── draw_act_dl.lua
│       ├── draw_nsw_dl.lua
│       ├── draw_qld_dl.lua
│       ├── draw_tas_dl.lua
│       ├── draw_vic_dl.lua
│       └── draw_wa_dl.lua
└── xsl/
    └── transformed_combined.xsl
```

## Test harness

`/home/ubuntu/projects/mediaserver/code/unittestforOCRProdV2.py`

Submits each test image to MediaServer, waits for the `_{STATE}_combined.xml`
output, applies the XSL transform, and compares extracted fields against a truth
table. The harness resolves the correct per-state file by reading `LICENSE_TYPE`
from the XML and matching the first token (`NSW_DL` → `NSW`) to the state code in
the filename.

Current pass rate: **8 / 8 (100%)**

NSW DOB ground-truth values verified:
- `NSW-DL-Test.png` → `18 MAR 1970`
- `NSW-DL.png` → `28 DEC 1975`
- `Sample DL 2.jpg` → `08 JAN 1992`

NSW Address ground-truth values verified:
- `NSW-DL-Test.png` → `22 THE NORTH WINTERFELL NSW 2000`
- `NSW-DL.png` → `1 SAMPLE ST SAMPLE TOWN NSW 2000`
- `Sample DL 2.jpg` → `150 TODMAN AVE KENSINGTON NSW 2033`

## Performance (13 threads)

MediaServer is configured with **`Threads=13` / `MaximumThreads=13`** in `mediaserver.cfg`,
running on a host with **16 logical CPUs** and **62.1 GB RAM**.

Benchmark run: **2026-05-28 07:15:16** — 8 test images, all states.

### Summary

| Metric | Value |
|--------|-------|
| Total images | 8 |
| Pass / Fail | 8 / 0 |
| Pass rate | **100%** |
| Total wall time | **8.6 s** |
| Avg per image | **~1.07 s** |
| CPU avg (16 CPUs) | 13.4% (min 0.0%, max 26.2%) |
| Memory peak | 9 418 MB (avg 9 393 MB — 16.0% of 62.1 GB) |
| Disk read | 0.00 MB |
| Disk write | 3.55 MB |

### Per-image processing time

| # | Image | State | Conf | Config time | Extract time | Result |
|---|-------|-------|------|-------------|--------------|--------|
| 1 | `ACT-DL.png` | ACT_DL | 95 | 0.293 s | 0.0001 s | PASS |
| 2 | `NSW-DL-Test.png` | NSW_DL | 99 | 0.922 s | 0.0001 s | PASS |
| 3 | `NSW-DL.png` | NSW_DL | 99 | 2.577 s | 0.0001 s | PASS |
| 4 | `QLD-DL.png` | QLD_DL | 99 | 0.386 s | 0.0000 s | PASS |
| 5 | `Sample Driver Licence - NSW (Front) 2.jpg` | NSW_DL | 99 | 1.001 s | 0.0000 s | PASS |
| 6 | `TAS-DL.png` | TAS_DL | 98 | 0.925 s | 0.0000 s | PASS |
| 7 | `VIC-DL-Front.jpg` | VIC_DL | 87 | 1.676 s | 0.0001 s | PASS |
| 8 | `WA-DL.png` | WA_DL | 99 | 0.771 s | 0.0001 s | PASS |

NSW cards are the slowest (0.922–2.577 s) due to the extra `CropCard` pre-processing step plus
four separate OCR passes (number, expiry, DOB, address). All other states complete under 1 s.
VIC is the second heaviest (1.676 s) owing to the two-region approach for number and name.
"Config time" covers the full MediaServer engine chain; "extract time" is the XSL post-processing
step and is negligible (< 1 ms) for all images.
