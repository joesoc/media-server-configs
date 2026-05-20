function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_nsw_dl: no ObjectRecognitionResult found in record, skipping")
        return false
    end

    local identifier = obj.identity and obj.identity.identifier or obj.name or "unknown"
    log("filter_nsw_dl: evaluating record with identifier='" .. tostring(identifier) .. "'")

    local matched = identifier == "NSW_DL"
        or (obj.IdentityData and obj.IdentityData.metadata and obj.IdentityData.metadata.documentType == "NSW")

    if matched then
        log("filter_nsw_dl: record PASSED filter (NSW_DL match)")
    else
        log("filter_nsw_dl: record REJECTED by filter")
    end

    return matched
end