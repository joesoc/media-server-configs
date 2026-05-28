-- filter_wa_dl.lua
-- Filters for WA_DL with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_wa_dl: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_wa_dl: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check both identifier and minimum confidence
    local matched = (ident == "WA_DL") and (confidence >= 98)

    if matched then
        log("filter_wa_dl: PASSED (WA_DL, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "WA_DL" then
            log("filter_wa_dl: REJECTED (WA_DL but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_wa_dl: REJECTED (not WA_DL)")
        end
    end

    return matched
end