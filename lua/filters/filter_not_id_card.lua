-- filter_not_id_card.lua
-- Filters for non ID (i.e. any ID with confidence lower than 40)

function pred(rec)
    -- The following will never be run cos if rec was ever null, this function wouldn't have been called in the first place.
    --if not rec then
    --    log("filter_not_id_card: no Record, skipping")
    --    return false
    --end

    local obj = rec.CombineOperationData.combinedRecords[1]
    if not obj then
        log("filter_not_id_card: no record 1 in combinedRecords array, so most likely no ObjectRecognitionResult in combinedRecords array, skipping")
        return true -- exit and proceed to OCR whole doc
    else
        obj = rec.CombineOperationData.combinedRecords[1].ObjectRecognitionResult 
            or rec.CombineOperationData.combinedRecords[1].ObjectRecognitionResultAndImage
        if not obj then
            log("filter_not_id_card: no ObjectRecognitionResult as record 1 in combinedRecords array, skipping")
            return true -- exit and proceed to OCR whole doc
        end
    end

    -- If we arrive here, we did find ObjectRecognitionResult/ObjectRecognitionResultAndImage,
    -- so we check for its confidence.

    local ident      = obj.identity and obj.identity.identifier or obj.name or "unknown"
    local confidence = obj.identity and obj.identity.confidence             or 0

    log("filter_not_id_card: identifier='" .. tostring(ident) .. "', confidence=" .. tostring(confidence))

    -- Check identifier (primary) or metadata fallback, plus minimum confidence
    local matched = 
        -- ident == "unknown" or confidence < 95
        ident == "unknown" 
        or (ident == "ACT_DL" and confidence < 95)
        or (ident == "NSW_DL" and confidence < 90)
        or (ident == "NT_DL"  and confidence < 95)
        or (ident == "QLD_DL" and confidence < 98)
        or (ident == "SA_DL"  and confidence < 98)
        or (ident == "TAS_DL" and confidence < 98)
        or (ident == "VIC_DL" and confidence < 98)
        or (ident == "WA_DL"  and confidence < 98)
        or (ident == "AU_MC"  and confidence < 98)
        or (ident == "AU_PPT" and confidence < 93)

    if matched then
        log("filter_not_id_card: PASSED (unknown or confidence=" .. tostring(confidence) .. ")")
    else
        if not ident == "unknown" then --or 
        --(obj.IdentityData and obj.IdentityData.metadata and obj.IdentityData.metadata.documentType == "ACT") 
        --then
            log("filter_not_id_card: REJECTED (unknown match but confidence=" .. tostring(confidence) .. " < 95)")
        else
            log("filter_not_id_card: REJECTED (not unknown)")
        end
    end

    return matched -- if true, that means confidence < 40, so exit and proceed to OCR whole doc; if false, that means confidence >= 40 so don't pass anything on to OCR whole doc.
end