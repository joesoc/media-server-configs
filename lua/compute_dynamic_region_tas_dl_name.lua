-- compute_dynamic_region_tas_dl_name.lua
-- Computes the OCR ROI for the Tasmania DL cardholder name.
-- The name (e.g. "CITIZEN" on line 1, "JOHN DAVID" on line 2) sits in the
-- upper-right portion of the card body, to the right of the photo.
--
-- Card geometry is identical to compute_dynamic_region_tas.lua —
-- the TAS_DL model detects the banner strip on the left of the card.

function rectangle(r)
    log("=== TAS_DL Name Rectangle Script v1 ===")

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

    -- === Name ROI ===
    -- "CITIZEN" (surname) and "JOHN DAVID" (given names) sit to the right of the
    -- photo, starting at roughly 35% from the card left edge.
    -- Both lines together span from ~13% to ~38% of card height.
    local roi = {
        left   = math.floor(card_left + card_width  * 0.25),
        top    = math.floor(card_top  + card_height * 0.13),
        width  = math.floor(card_width  * 0.25),
        height = math.floor(card_height * 0.13),
        label  = "TAS_DL_Name"
    }

    if roi.top  < 0 then roi.top  = 0 end
    if roi.left < 0 then roi.left = 0 end

    log(string.format("[ROI] Name -> L:%d T:%d W:%d H:%d",
        roi.left, roi.top, roi.width, roi.height))

    return { roi }
end
