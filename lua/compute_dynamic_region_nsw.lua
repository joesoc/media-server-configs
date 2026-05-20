function rectangle(r)
    log("=== NSW_DL Rectangle Script v8 - Tighter Card ===")
    
    local result = r.ObjectRecognitionResult or 
                   r.ObjectRecognitionResultAndImage or 
                   r.ObjectRecognitionResultAndSource
    
    if not result then 
        log("ERROR: No ObjectRecognitionResult found")
        return nil 
    end

    local identifier = result.name or 
                      (result.identity and result.identity.identifier) or 
                      (result.IdentityData and result.IdentityData.name) or "unknown"
    
    if not string.find(identifier:upper(), "NSW") then 
        log("Not NSW_DL, skipping: " .. tostring(identifier))
        return nil 
    end

    local boundary = result.boundary or result.region
    if not boundary or not boundary.point then
        log("No boundary points found")
        return nil
    end

    local points = boundary.point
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

    -- === Tighter card estimation ===
    local card_left   = min_x - lw * 0.53
    local card_top    = min_y - lh * 0.04
    local card_width  = lw * 1.18
    local card_height = lh * 4.2

    log(string.format("[Card] L:%.0f T:%.0f W:%.0f H:%.0f", card_left, card_top, card_width, card_height))

    -- === Licence Number ROI - Tight and precise ===
    local license_number_roi = {
        left   = math.floor(card_left + card_width * 0.01),
        top    = math.floor(card_top  + card_height * 0.81),
        width  = math.floor(card_width * 0.33),
        height = math.floor(card_height * 0.085),
        label  = "NSW_DL_Licence_Number"
    }

    -- Safety clamp
    if license_number_roi.top < 0 then license_number_roi.top = 10 end
    if license_number_roi.left < 0 then license_number_roi.left = 10 end

    log(string.format("[ROI] Licence No -> L:%d T:%d W:%d H:%d", 
        license_number_roi.left, license_number_roi.top, license_number_roi.width, license_number_roi.height))

    -- Card boundary (for debugging only)
    local card_box = {
        left = math.floor(card_left),
        top = math.floor(card_top),
        width = math.floor(card_width),
        height = math.floor(card_height),
        label = "NSW_DL_Card"
    }

    return { license_number_roi }
end