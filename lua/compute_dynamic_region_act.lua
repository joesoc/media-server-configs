function rectangle(r)
    log("=== ACT_DL Rectangle Script v4 ===")
    
    local result = r.ObjectRecognitionResultAndImage
    if not result or not result.boundary or not result.boundary.point then return nil end

    local identifier = result.identity and result.identity.identifier or "unknown"
    if identifier ~= "ACT_DL" then return nil end

    local current_time = os.time()
    if not _G.last_process_time or (current_time - _G.last_process_time > 1) then
        _G.roi_generated = false
    end
    _G.last_process_time = current_time
    if _G.roi_generated then return nil end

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

    -- Better full card estimation
    local card_left   = min_x - lw * 0.08
    local card_top    = min_y - lh * 0.15
    local card_width  = lw * 1.35
    local card_height = lh * 6.8     -- ← Increased

    log(string.format("[Card] L:%.0f T:%.0f W:%.0f H:%.0f", card_left, card_top, card_width, card_height))

    -- Licence Number ROI - tuned from ACT-DL.png
    local red_roi = {
        left   = math.floor(card_left + card_width * 0.18),
        top    = math.floor(card_top  + card_height * 0.44),   -- 42% down the card
        width  = math.floor(card_width * 0.18),
        height = math.floor(card_height * 0.07),
        label  = "ACT_DL_Number_Region"
    }

    log(string.format("[ROI v4] Licence No -> L:%d T:%d W:%d H:%d", 
        red_roi.left, red_roi.top, red_roi.width, red_roi.top))

    local green = {
        left = math.floor(min_x), top = math.floor(min_y),
        width = math.floor(lw), height = math.floor(lh),
        label = "ACT_DL_Landmark"
    }

    _G.roi_generated = true
    return { red_roi }
end