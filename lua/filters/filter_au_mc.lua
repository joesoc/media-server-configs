-- filter_au_mc.lua
-- Filters for AU_MC with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_au_mc: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_au_mc: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check both identifier and minimum confidence
    local matched = (ident == "AU_MC") and (confidence >= 98)

    if matched then
        log("filter_au_mc: PASSED (AU_MC, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "AU_MC" then
            log("filter_au_mc: REJECTED (AU_MC but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_au_mc: REJECTED (not AU_MC)")
        end
    end

    return matched
end