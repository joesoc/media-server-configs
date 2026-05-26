-- compute_dynamic_region_tas_dl_name.lua
-- Computes the OCR ROI for the Tasmania DL cardholder name.
-- The name (e.g. "CITIZEN" on line 1, "JOHN DAVID" on line 2) sits in the
-- upper-right portion of the card body, to the right of the photo.
--
-- Card geometry is identical to compute_dynamic_region_tas.lua —
-- the TAS_DL model detects the banner strip on the left of the card.

function rectangle(r)
    log("=== TAS_DL Name Rectangle Script v2 (fixed 2026-05-26) ===")
    -- Backup taken with ID 20260526_005758 before this change.
    -- Revert with: code/ops/revert_tas_name_fix.sh 20260526_005758
    -- See plan section "TAS Name Field Failure — Deep Dive Findings" + "Additional Configuration Levers".

    local result = r.ObjectRecognitionResult
                or r.ObjectRecognitionResultAndImage
                or r.ObjectRecognitionResultAndSource
    if not result or not result.boundary or not result.boundary.point then
        log("ERROR: no boundary found")
        return nil
    end

    local identifier = result.identity and result.identity.identifier or "unknown"
    if identifier ~= "TAS_DL" then
        log("Not TAS_DL, skipping: " .. tostring(identifier))
        return nil
    end

    local points = result.boundary.point
    local min_x, min_y = 1000000, 1000000
    local max_x, max_y = -1000000, -1000000

    for _, p in ipairs(points) do
        min_x = math.min(min_x, p.x)
        min_y = math.min(min_y, p.y)
        max_x = math.max(max_x, p.x)
        max_y = math.max(max_y, p.y)
    end

    local lw = max_x - min_x
    local lh = max_y - min_y

    -- Same card extrapolation as compute_dynamic_region_tas.lua
    local card_left   = min_x - lw * 0.175
    local card_top    = min_y * 0.203
    local card_width  = lw * 3
    local card_height = lh * 11

    log(string.format("[Card] L:%.0f T:%.0f W:%.0f H:%.0f", card_left, card_top, card_width, card_height))

    -- === Name ROI (v3 - 2026-05-26) ===
    -- Reduced height from 0.22 → 0.155. The 0.22 value was pulling in address
    -- lines ("5 SAMPLE ROAD", "TREVALLYN 7250") below the name, visible in
    -- debug/TAS-DL_tas_dl_name_pre_ocr.png. 0.155 covers "CITIZEN" + "JOHN DAVID"
    -- with sufficient vertical padding for OCR without reaching the address block.
    local roi = {
        left   = math.floor(card_left + card_width  * 0.22),
        top    = math.floor(card_top  + card_height * 0.116),
        width  = math.floor(card_width  * 0.28),
        height = math.floor(card_height * 0.155),
        label  = "TAS_DL_Name"
    }

    if roi.top  < 0 then roi.top  = 0 end
    if roi.left < 0 then roi.left = 0 end

    log(string.format("[ROI] Name -> L:%d T:%d W:%d H:%d",
        roi.left, roi.top, roi.width, roi.height))

    return { roi }
end
