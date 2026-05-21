-- compute_dynamic_region_vic.lua
-- Computes the OCR ROI for the Victoria DL licence number.
-- The licence number (9 digits, e.g. 987654321) is in the top-right of the card,
-- below the "LICENCE NO." label.
--
-- VIC_DL ObjectRecognition is trained on the "DRIVER LICENCE / VICTORIA AUSTRALIA"
-- banner, which spans the full card width but is only ~13% of the card height.
-- We extrapolate the full card from the detected banner bounding box.

function rectangle(r)
    log("=== VIC_DL Rectangle Script v1 ===")

    local result = r.ObjectRecognitionResult
                or r.ObjectRecognitionResultAndImage
                or r.ObjectRecognitionResultAndSource
    if not result or not result.boundary or not result.boundary.point then
        log("ERROR: no boundary found")
        return nil
    end

    local identifier = result.identity and result.identity.identifier or "unknown"
    if identifier ~= "VIC_DL" then
        log("Not VIC_DL, skipping: " .. tostring(identifier))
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

    -- The "DRIVER LICENCE / VICTORIA AUSTRALIA" banner spans essentially the full
    -- card width and is ~12.8% of the card height.  Extrapolate the full card:
    local card_left   = min_x
    local card_top    = min_y
    local card_width  = lw             -- banner spans full card width
    local card_height = lh * 7.8       -- banner ≈ 1/7.8 of card height

    log(string.format("[Card] L:%.0f T:%.0f W:%.0f H:%.0f", card_left, card_top, card_width, card_height))

    -- === Licence Number ROI ===
    -- "LICENCE NO." label + 9-digit number are in the top-right corner.
    -- Fractions tuned from VIC-DL-Front.jpg (792×508 px):
    --   number starts at ~62% from left, ~16% from top; width ~38%, height ~13%.
    -- TODO: fine-tune after first test run using the debug pre_ocr PNG.
    local roi = {
        left   = math.floor(card_left + card_width * 1.1),
        top    = math.floor(card_top  + card_height * 0.16),
        width  = math.floor(card_width * 0.38),
        height = math.floor(card_height * 0.13),
        label  = "VIC_DL_Licence_Number"
    }

    if roi.top < 0 then roi.top = 0 end
    if roi.left < 0 then roi.left = 0 end

    log(string.format("[ROI] Licence No -> L:%d T:%d W:%d H:%d",
        roi.left, roi.top, roi.width, roi.height))

    return { roi }
end
