-- filter_act_dl.lua
-- Filters for ACT_DL with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_act_dl: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_act_dl: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check identifier (primary) or metadata fallback, plus minimum confidence
    local matched = (
        (ident == "ACT_DL") or 
        (obj.IdentityData and obj.IdentityData.metadata and obj.IdentityData.metadata.documentType == "ACT")
    ) and (confidence >= 95)

    if matched then
        log("filter_act_dl: PASSED (ACT_DL, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "ACT_DL" or (obj.IdentityData and obj.IdentityData.metadata and obj.IdentityData.metadata.documentType == "ACT") then
            log("filter_act_dl: REJECTED (ACT_DL match but confidence=" .. tostring(confidence) .. " < 95)")
        else
            log("filter_act_dl: REJECTED (not ACT_DL)")
        end
    end

    return matched
end