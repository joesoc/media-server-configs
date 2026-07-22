-- compute_dynamic_region_qld.lua
-- Computes the OCR ROI for the Queensland DL licence number.
-- The licence number (9 digits, e.g. 082 835 927) is top-right of the card.
--
-- ObjectRecognition detects two QLD_DL features - neither is the full card:
--   A) Top-left "Queensland" text  (approx x:0-35%, y:0-15% of card)
--   B) Bottom-right QLD Gov logo   (approx x:69-97%, y:74-91% of card)
-- The script identifies which feature it has and infers the full card
-- extent from the known fractional positions of that feature.
--
-- Licence number position relative to full card: x 65-98%, y 3-14%

function rectangle(r)
    log("=== QLD_DL Rectangle Script v2 ===")

    local result = r.ObjectRecognitionResult
                or r.ObjectRecognitionResultAndImage
                or r.ObjectRecognitionResultAndSource
    if not result or not result.boundary or not result.boundary.point then
        log("ERROR: no boundary found")
        return nil
    end

    local identifier = result.identity and result.identity.identifier or "unknown"
    if identifier ~= "QLD_DL" then
        log("Not QLD_DL, skipping: " .. tostring(identifier))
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

    local feat_w  = max_x - min_x
    local feat_h  = max_y - min_y
    local feat_cy = (min_y + max_y) / 2

    log(string.format("[Feature] min=(%d,%d) max=(%d,%d) feat_w=%d feat_h=%d cy=%.0f",
        min_x, min_y, max_x, max_y, feat_w, feat_h, feat_cy))

    local card_left, card_top, card_width, card_height

    if feat_cy < 150 then
        -- Feature A: top-left "Queensland" text  (0-35% wide, 0-15% tall)
        log("[Feature type] TOP-LEFT (Queensland text)")
        card_left   = min_x
        card_top    = min_y
        card_width  = feat_w / 0.35
        card_height = card_width / 1.585   -- standard DL aspect ratio
    else
        -- Feature B: bottom-right QLD Gov logo  (69-97% wide, 74-91% tall)
        log("[Feature type] BOTTOM-RIGHT (QLD Gov logo)")
        card_width  = feat_w / 0.28
        card_height = feat_h / 0.17
        card_left   = (max_x + card_width * 0.03) - card_width
        card_top    = (max_y + card_height * 0.09) - card_height
    end

    if card_left < 0 then card_left = 0 end
    if card_top  < 0 then card_top  = 0 end

    log(string.format("[Inferred Card] L:%.0f T:%.0f W:%.0f H:%.0f",
        card_left, card_top, card_width, card_height))

    -- Licence number ROI: top-right corner of card
    -- Approximate position: x 65-98%, y 3-14%
    local roi = {
        left   = math.floor(card_left + card_width  * 0.35),
        top    = math.floor(card_top  + card_height * 0.26),
        width  = math.floor(card_width  * 0.17),
        height = math.floor(card_height * 0.06),
        label  = "QLD_DL_Date_Of_Birth"
    }

    if roi.top  < 0 then roi.top  = 0 end
    if roi.left < 0 then roi.left = 0 end

    log(string.format("[ROI] Date Of Birth -> L:%d T:%d W:%d H:%d",
        roi.left, roi.top, roi.width, roi.height))

    return { roi }
end
