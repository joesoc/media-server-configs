-- filter_sa_dl.lua
-- Filters for SA_DL with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_sa_dl: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_sa_dl: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check both identifier and minimum confidence
    local matched = (ident == "SA_DL") and (confidence >= 98)

    if matched then
        log("filter_sa_dl: PASSED (SA_DL, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "SA_DL" then
            log("filter_sa_dl: REJECTED (SA_DL but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_sa_dl: REJECTED (not SA_DL)")
        end
    end

    return matched
end