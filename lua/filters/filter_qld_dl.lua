-- filter_qld_dl.lua
-- Filters for QLD_DL with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_qld_dl: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_qld_dl: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check both identifier and minimum confidence
    local matched = (ident == "QLD_DL") and (confidence >= 98)

    if matched then
        log("filter_qld_dl: PASSED (QLD_DL, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "QLD_DL" then
            log("filter_qld_dl: REJECTED (QLD_DL but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_qld_dl: REJECTED (not QLD_DL)")
        end
    end

    return matched
end