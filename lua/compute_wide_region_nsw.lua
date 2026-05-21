-- compute_wide_region_nsw.lua
-- Pass 1 of two-pass NSW OCR.
-- Returns a wide strip covering the lower-left of the card where the
-- "Licence No" label and the licence number both sit.
-- The strip is intentionally generous so that any layout variation is captured.

function rectangle(r)
    log("=== NSW Wide Strip (Pass 1) ===")

    local result = r.ObjectRecognitionResult
                or r.ObjectRecognitionResultAndImage
                or r.ObjectRecognitionResultAndSource
    if not result then
        log("No ObjectRecognitionResult")
        return nil
    end

    local identifier = (result.identity and result.identity.identifier) or "unknown"
    if not string.find(identifier:upper(), "NSW") then
        log("Not NSW_DL, skipping: " .. tostring(identifier))
        return nil
    end

    local boundary = result.boundary or result.region
    if not boundary or not boundary.point then
        log("No boundary points")
        return nil
    end

    -- Compute card dimensions from the recognised header strip
    local points = boundary.point
    local min_x, min_y = 1000000, 1000000
    local max_x, max_y = -1000000, -1000000
    for _, p in ipairs(points) do
        min_x = math.min(min_x, p.x)
        min_y = math.min(min_y, p.y)
        max_x = math.max(max_x, p.x)
        max_y = math.max(max_y, p.y)
    end

    local lw = max_x - min_x  -- header width
    local lh = max_y - min_y  -- header height

    local card_left   = min_x - lw * 0.53
    local card_top    = min_y - lh * 0.04
    local card_width  = lw * 1.18
    local card_height = lh * 4.2

    log(string.format("[Card] L:%.0f T:%.0f W:%.0f H:%.0f",
        card_left, card_top, card_width, card_height))

    -- Wide strip: covers 65 – 95 % of the card height, left 55 % of card width.
    -- This spans from well above the "Licence No" label down through the number
    -- row, accommodating both large and small card images.
    local roi = {
        left   = math.max(0, math.floor(card_left)),
        top    = math.max(0, math.floor(card_top + card_height * 0.65)),
        width  = math.floor(card_width * 0.55),
        height = math.floor(card_height * 0.30),
        label  = "NSW_Wide_Strip"
    }

    log(string.format("[Wide ROI] L:%d T:%d W:%d H:%d",
        roi.left, roi.top, roi.width, roi.height))

    return { roi }
end
