-- filter_tas_dl.lua
-- Filters for TAS_DL with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_tas_dl: no ObjectRecognitionResult, skipping")
        return false
    end

    local identifier = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_tas_dl: identifier='" .. tostring(identifier) .. "', confidence=" .. tostring(confidence))

    -- Check both identifier and minimum confidence
    local matched = (identifier == "TAS_DL") and (confidence >= 98)

    if matched then
        log("filter_tas_dl: PASSED (TAS_DL, confidence=" .. tostring(confidence) .. ")")
    else
        if identifier == "TAS_DL" then
            log("filter_tas_dl: REJECTED (TAS_DL but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_tas_dl: REJECTED (not TAS_DL)")
        end
    end

    return matched
end