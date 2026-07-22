# media-server-configs

Configuration and Lua for an **IDOL MediaServer 26.3** pipeline that OCRs
Australian identity documents for Kapish / OpenText CDDRI integration.

## Supported document types

| Type | ObjectRecognition id | Fields (OCR engines) |
|------|----------------------|----------------------|
| ACT DL | `ACT_DL` | Licence number, names, address |
| NSW DL | `NSW_DL` | Licence number, card number, expiry, DOB, names, address |
| QLD DL | `QLD_DL` | Licence number, DOB, names |
| TAS DL | `TAS_DL` | Licence number, names |
| VIC DL | `VIC_DL` | Licence number, names |
| WA DL | `WA_DL` | Licence number, names |
| NT DL | `NT_DL` | Licence number, names |
| SA DL | `SA_DL` | Licence number, names |
| Passport | `AU_PPT` | Passport number, names |
| Medicare | `AU_MC` | Medicare number, names |
| Unidentified | (no/weak match) | Whole-document OCR text |

## Pipeline architecture

```
Source image
  │
  ▼
ObjectRecognition          Documents DB, SIM2 (rotation-invariant)
  │
  ▼
RotateTask                 Upright image from OR boundary
  │
  ├── Filter_ACT_DL  → DynamicRegion → OCR (CDDRI names)
  ├── Filter_NSW_DL  → CropCard → DynamicRegion → OCR …
  ├── … NT / SA / QLD / TAS / VIC / WA …
  ├── Filter_AU_PPT  → Passport OCR
  ├── Filter_AU_MC   → Medicare OCR
  └── ObjRecCombineSrc → FilterNoDetectLandmark → UnidentifiedDocument-Contents
         │
         ▼
  CombineResultsWithSources
         Input0  = ObjRecCombineSrc.Output   ← all OR identities
         Input1+ = DriversLicense-* / Passport-* / Medicare-* / Unidentified-*
         │
         ▼
  FilterBestMatchFinal     ★ best-match-wins (highest OR confidence only)
         │
         ▼
  Response                 CDDRI-facing OCR tracks for the winning type only

  (debug, parallel)
  CombineOCRResults_<STATE> → WriteCombinedXML_<STATE> → output/kapish_debug/
```

### Best-match-wins

Object Recognition can return multiple identities for one image (e.g. `ACT_DL` @
98% and `AU_PPT` @ 93%). Per-state filters each see **one** result and can both
pass, producing mixed DL + passport OCR.

`FilterBestMatchFinal` (`lua/filters/filter_best_match_final.lua`) selects the
highest-confidence identity and drops conflicting OCR from `Response`.

Validated on `ACT-DL.png`: Response contains only `DriversLicense-*` fields.

**Important:** Lua scripts load from MediaServer `LuaDirectory=configurations/lua`.
Paths like `LuaScript = filters/foo.lua` resolve to `configurations/lua/filters/foo.lua`.

## Configs

| File | Purpose |
|------|---------|
| **`Kapish_debug.cfg`** | **Current** full pipeline (CDDRI names + best-match + debug writers). Same content as `Kapish_debug_testnooutputsrc.cfg`. |
| **`Kapish_debug_testnooutputsrc.cfg`** | Explicit name used on GPU MediaServer deployments. |
| `inactive/Kapish_debug.cfg.pre-cddri-bestmatch` | Previous 6-state debug cfg (pre CDDRI rename / best-match). |
| `inactive/Kapish.cfg` | Older production-style cfg. |
| `inactive/*` | Other archived experiments. |

Deploy the active cfg as MediaServer `ConfigName` of your choice (often
`Kapish_debug` or `Kapish_debug_testnooutputsrc`).

## CDDRI engine naming

OCR engines use `<OBJECT_TYPE>-<REGION>[-<FIELD>]` so the CDDRI agent can map
fields automatically:

| Old (legacy) | New (CDDRI) |
|--------------|-------------|
| `OCR_ACT_DL_Number` | `DriversLicense-ACT-LicenceNumber` |
| `OCR_NSW_DL_Address` | `DriversLicense-NSW-Address` |
| `OCR_AU_PPT_PassportNumber` | `Passport-PassportNumber` |
| `OCR_AU_MC_MedicareNumber` | `MedicareCard-MedicareNumber` |
| (fallback) | `UnidentifiedDocument-Contents` |

State-agnostic grouping engines (`DriversLicense-LicenceNumber`,
`DriversLicense-Names`, …) combine mutually exclusive per-state tracks for CDDRI.

XSL for the agent response template:

```text
xsl/response_templates/toAgentDataResponse.xsl
```

Debug combined XML transform (per-state writers):

```text
xsl/transformed_combined.xsl
```

## Repository layout

```
Kapish_debug.cfg                         # Active session config
Kapish_debug_testnooutputsrc.cfg         # Same (deploy alias)
lua/
  filters/                               # State / passport / medicare / best-match / non-ID
  draw/                                  # Pre-OCR debug overlays
  compute_dynamic_region_*.lua           # Field ROIs
  crop_card_nsw.lua
  cddri/                                 # Optional CDDRI helper scripts
xsl/
  transformed_combined.xsl
  response_templates/toAgentDataResponse.xsl
objectrecognitionDB/                     # Documents OR database snapshot
inactive/                                # Archived configs
examples/                                # Stock MediaServer examples
python/                                  # Load tests / unit tests
```

## Deploy to MediaServer

```bash
MS_ROOT=/path/to/MediaServer_26.3.0_LINUX_X86_64

cp Kapish_debug.cfg "$MS_ROOT/configurations/"
# or: Kapish_debug_testnooutputsrc.cfg

cp -a lua/. "$MS_ROOT/configurations/lua/"
mkdir -p "$MS_ROOT/configurations/xsl/response_templates"
cp xsl/transformed_combined.xsl "$MS_ROOT/configurations/xsl/"
cp xsl/response_templates/toAgentDataResponse.xsl \
   "$MS_ROOT/configurations/xsl/response_templates/"

mkdir -p "$MS_ROOT/output/kapish_debug"
```

Import / train the `Documents` Object Recognition database if the host does not
already have Kapish templates (`ACT_DL`, `NSW_DL`, … `AU_PPT`, `AU_MC`).

## Quick test

```bash
curl -sk "https://<host>:14000/action=Process" \
  --data-urlencode "ConfigName=Kapish_debug_testnooutputsrc" \
  --data-urlencode "Source=/data/images/Kapish/ACT-DL.png" \
  --data-urlencode "Synchronous=false"
# Poll QueueInfo until Finished; Response tracks should be DriversLicense-* only
# lua.log: filter_best_final: winner=ACT_DL @ 98
```

## Key engineering decisions

### Best-match after OCR (not inside state filters)

State filters receive one ObjectRecognition result per invocation. Global
winner selection requires a later stage that sees all identities
(`ObjRecCombineSrc` / OR results on the master combine).

### Filter as Combine primary (debug writers)

Per-state `CombineOCRResults_*` still use the filter output as a primary gate so
debug XML only writes for the states that fired. Best-match cleans the CDDRI
`Response` path separately.

### NSW card pre-processing

NSW images use crop-to-card before field ROIs. Address ROI fractions are tuned
against reconstructed card geometry (see comments in
`lua/compute_dynamic_region_nsw_dl_address.lua`).

### Lua path

Never deploy Kapish Lua only under `configurations/filters/` without
`LuaDirectory` pointing there. Default is `configurations/lua`.

## Changelog (merge: CDDRI + best-match)

Merged from GPU MediaServer 26.3 Kapish workstream into this repo:

- Full multi-doc pipeline: NT, SA, passport, Medicare, unidentified fallback
- CDDRI OCR engine rename + grouping engines + Response wiring
- `FilterBestMatchFinal` + `filter_best_match_final.lua`
- Updated `transformed_combined.xsl` (unidentified schema, extra states)
- `xsl/response_templates/toAgentDataResponse.xsl`
- Additional ROI / draw / filter Lua for new document types
- Preserved improved NSW address ROI from prior `main`
- Archived pre-merge `Kapish_debug.cfg` under `inactive/`

## Related docs

| File | Content |
|------|---------|
| `PROGRESS_REPORT.md` | Historical progress notes |
| `WHITE_PAPER.md` | Design write-up |
| `inactive/` | Older configs |
