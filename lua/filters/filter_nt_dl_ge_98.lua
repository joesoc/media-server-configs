-- filter_nt_dl.lua
-- Filters for NT_DL with confidence 98 or higher

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_nt_dl: no ObjectRecognitionResult, skipping")
        return false
    end

    local ident = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_nt_dl: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check both identifier and minimum confidence
    local matched = (ident == "NT_DL") and (confidence >= 98)

    if matched then
        log("filter_nt_dl: PASSED (NT_DL, confidence=" .. tostring(confidence) .. ")")
    else
        if ident == "NT_DL" then
            log("filter_nt_dl: REJECTED (NT_DL but confidence=" .. tostring(confidence) .. " < 98)")
        else
            log("filter_nt_dl: REJECTED (not NT_DL)")
        end
    end

    return matched
end