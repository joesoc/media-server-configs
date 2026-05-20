function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_act_dl: no ObjectRecognitionResult found in record, skipping")
        return false
    end

    local identifier = obj.identity and obj.identity.identifier or obj.name or "unknown"
    log("filter_act_dl: evaluating record with identifier='" .. tostring(identifier) .. "'")

    local matched = identifier == "ACT_DL"
        or (obj.IdentityData and obj.IdentityData.metadata and obj.IdentityData.metadata.documentType == "ACT")

    if matched then
        log("filter_act_dl: record PASSED filter (ACT_DL match)")
    else
        log("filter_act_dl: record REJECTED by filter")
    end

    return matched
end