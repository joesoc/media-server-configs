-- filter_vic_dl.lua
-- Filters for VIC_DL with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_vic_dl: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_vic_dl: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check both identifier and minimum confidence
    local matched = (ident == "VIC_DL") and (confidence >= 98)

    if matched then
        log("filter_vic_dl: PASSED (VIC_DL, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "VIC_DL" then
            log("filter_vic_dl: REJECTED (VIC_DL but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_vic_dl: REJECTED (not VIC_DL)")
        end
    end

    return matched
end