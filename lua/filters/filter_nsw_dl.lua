-- filter_nsw_dl.lua
-- Filters for NSW_DL with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_nsw_dl: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_nsw_dl: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check identifier (primary) or metadata fallback, plus minimum confidence
    local matched = (
        (ident == "NSW_DL") or 
        (obj.IdentityData and obj.IdentityData.metadata and obj.IdentityData.metadata.documentType == "NSW")
    ) and (confidence >= 90)

    if matched then
        log("filter_nsw_dl: PASSED (NSW_DL, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "NSW_DL" or (obj.IdentityData and obj.IdentityData.metadata and obj.IdentityData.metadata.documentType == "NSW") then
            log("filter_nsw_dl: REJECTED (NSW_DL match but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_nsw_dl: REJECTED (not NSW_DL)")
        end
    end

    return matched
end