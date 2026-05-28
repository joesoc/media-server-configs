# media-server-configs

Configuration files for an IDOL MediaServer 26.2 pipeline that performs OCR-based
extraction of fields from Australian driver's licences (6 states/territories).

## Supported states

| State | Fields extracted |
|-------|-----------------|
| ACT | Licence number |
| NSW | Licence number, expiry date |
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
  ├──► Filter_NSW_DL  ──► DynamicRegion ──► CropCard ──► OCR (number, expiry)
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
| NSW | `NSW_DL_NUMBER`, `NSW_CONFIDENCE`, `NSW_DL_EXPIRY` |
| QLD | `QLD_DL_NUMBER`, `QLD_CONFIDENCE` |
| TAS | `TAS_DL_NUMBER`, `TAS_DL_NAME`, `TAS_CONFIDENCE` |
| VIC | `VIC_DL_NUMBER`, `VIC_DL_NAME`, `VIC_CONFIDENCE` |
| WA | `WA_DL_NUMBER`, `WA_DL_NAME`, `WA_CONFIDENCE` |

## NSW card pre-processing

NSW images go through an extra crop step before OCR:

1. `DynamicRegion_NSW_DL_Card` — computes the card boundary from the SIM2 polygon
2. `CropCard_NSW` — crops to just the card face (removes background)
3. Number and Expiry OCR both run on the cropped card coordinates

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

### NSW Expiry — fontSize sort
The NSW expiry region sometimes returns multiple OCR candidates. The date line has
a significantly larger font than any noise fragment. The XSL sorts `OCRResult`
elements by `fontSize` descending and selects `position() = 1` to reliably pick
the date text.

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
