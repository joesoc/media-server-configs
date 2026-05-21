function pred(rec)
    local obj = rec.ObjectRecognitionResult or rec.ObjectRecognitionResultAndImage
    if not obj then
        log("filter_vic_dl: no ObjectRecognitionResult found in record, skipping")
        return false
    end

    local identifier = obj.identity and obj.identity.identifier or obj.name or "unknown"
    log("filter_vic_dl: evaluating record with identifier='" .. tostring(identifier) .. "'")

    local matched = identifier == "VIC_DL"

    if matched then
        log("filter_vic_dl: record PASSED filter (VIC_DL match)")
    else
        log("filter_vic_dl: record REJECTED by filter")
    end

    return matched
end
