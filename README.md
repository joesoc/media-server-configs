# media-server-configs

Configuration files for an IDOL MediaServer 26.2 pipeline that performs OCR-based
extraction of Australian driver's licence numbers from images.

## What it does

1. **ObjectRecognition** — detects whether the input image contains an ACT or NSW
   driver's licence using a trained `Documents` database.
2. **Rotation** — rotates the detected licence to a normalised orientation.
3. **Dynamic region selection** — computes the bounding rectangle of the licence
   number field based on the detected card geometry (separate Lua scripts for ACT
   and NSW layouts).
4. **OCR** — extracts the licence number text from the computed region.
5. **Output** — writes a structured XML document containing the licence type,
   detection confidence, and extracted number.

## Configs

| File | Purpose |
|------|---------|
| `Kapish.cfg` | Production pipeline — ObjectRecognition → OCR → XML output |
| `Kapish_debug.cfg` | Debug variant — same pipeline plus annotated PNG images saved to `output/debug/` showing the computed OCR region rectangle overlaid on each processed image |

## Structure

```
configurations/
├── Kapish.cfg                  # Production config
├── Kapish_debug.cfg            # Debug config
├── lua/
│   ├── compute_dynamic_region_act.lua   # ACT licence number ROI calculation
│   ├── compute_dynamic_region_nsw.lua   # NSW licence number ROI calculation
│   ├── combine_ocr_results.lua          # Merges ObjectRecognition + OCR results
│   ├── filters/
│   │   ├── filter_act_dl.lua            # Passes ACT_DL detections only
│   │   └── filter_nsw_dl.lua            # Passes NSW_DL detections only
│   └── draw/
│       ├── draw_act_dl.lua              # Debug overlay for ACT images
│       └── draw_nsw_dl.lua              # Debug overlay for NSW images
└── xsl/
    └── transformed_combined.xsl         # XSLT transform for XML output
```
