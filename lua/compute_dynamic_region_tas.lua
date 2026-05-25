-- compute_dynamic_region_tas.lua
-- Computes the OCR ROI for the Tasmania DL licence number.
-- The licence number (7 digits, e.g. 5548604) is in the top-left of the card,
-- below the "LICENCE NO." label.
--
-- TAS_DL is trained on the full card image, so the ObjectRecognition
-- boundary IS the card — no expansion factors needed.

function rectangle(r)
    log("=== TAS_DL Rectangle Script v1 ===")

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

    -- ObjectRecognition matches the "DRIVER LICENCE TASMANIA AUSTRALIA" banner
    -- at the top of the card, not the full card. Extrapolate the full card:
    --   Banner spans nearly the full card width but is only ~8% of the card height.
    local card_left   = min_x - lw * 0.175
    local card_top    = min_y * 0.203
    local card_width  = lw * 3
    local card_height = lh * 11

    log(string.format("[Card] L:%.0f T:%.0f W:%.0f H:%.0f", card_left, card_top, card_width, card_height))

    -- === Licence Number ROI ===
    -- Target the "5548604" printed below the "LICENCE NO" label in the top-left
    -- of the card body (~15% down from card top, ~1% from left edge).
    -- This avoids the large centre-row number which sits adjacent to the DOB date
    -- and causes OCR to bleed into "07 JUN 1965".
    local roi = {
        left   = math.floor(card_left + card_width * 0.01),
        top    = math.floor(card_top  + card_height * 0.15),
        width  = math.floor(card_width * 0.15),
        height = math.floor(card_height * 0.10),
        label  = "TAS_DL_Licence_Number"
    }

    if roi.top < 0 then roi.top = 0 end
    if roi.left < 0 then roi.left = 0 end

    log(string.format("[ROI] Licence No -> L:%d T:%d W:%d H:%d",
        roi.left, roi.top, roi.width, roi.height))

    return { roi }
end
