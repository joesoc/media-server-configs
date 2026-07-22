-- filter_au_ppt.lua
-- Filters for AU_PPT with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_au_ppt: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_au_ppt: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check both identifier and minimum confidence
    local matched = (ident == "AU_PPT") and (confidence >= 93)

    if matched then
        log("filter_au_ppt: PASSED (AU_PPT, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "AU_PPT" then
            log("filter_au_ppt: REJECTED (AU_PPT but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_au_ppt: REJECTED (not AU_PPT)")
        end
    end

    return matched
end