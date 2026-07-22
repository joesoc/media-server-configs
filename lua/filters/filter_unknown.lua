-- filter_unknown.lua
-- Passes records where no known state DL was recognised by ObjectRecognition,
-- or where the recognised identifier does not match any supported state.
-- These images are forwarded to a full-image OCR fallback engine so that the
-- raw OCR text is still captured and written to the output XML.

local KNOWN_STATES = {
    ACT_DL = true,
    NSW_DL = true,
    QLD_DL = true,
    TAS_DL = true,
    VIC_DL = true,
    WA_DL  = true,
}

function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_unknown: no ObjectRecognitionResult — passing as unknown")
        return true
    end

    local ident      = obj.identity and obj.identity.identifier or ""
    local confidence = obj.identity and obj.identity.confidence or 0

    log("filter_unknown: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    if KNOWN_STATES[ident] then
        log("filter_unknown: REJECTED (known state '" .. ident .. "' handled by its own filter)")
        return false
    end

    log("filter_unknown: PASSED (no known state DL identified, forwarding to full-image OCR)")
    return true
end
