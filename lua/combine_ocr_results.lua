-- combine_ocr_results.lua
function pred(input)
    log("=== [Lua Combine] Starting combine_ocr_results.lua ===")
    log("Raw input type: " .. type(input))

    local result = {}

    -- Try different possible structures MediaServer might pass
    local act_ocr = nil
    local nsw_ocr = nil
    local qld_ocr = nil
    local tas_ocr = nil
    local obj_rec = nil

    if type(input) == "table" then
        -- Common patterns in MediaServer combine Lua
        if input.record0 then
            act_ocr = input.record0.OCRResult
            log("Found record0 → ACT OCR")
        end
        if input.record1 then
            nsw_ocr = input.record1.OCRResult
            log("Found record1 → NSW OCR")
        end
        if input.record2 then
            qld_ocr = input.record2.OCRResult
            log("Found record2 → QLD OCR")
        end
        if input.record3 then
            tas_ocr = input.record3.OCRResult
            log("Found record3 → TAS OCR")
        end

        -- ObjectRecognition (sometimes comes as extra data)
        if input.ObjectRecognitionResult or (input[1] and input[1].ObjectRecognitionResult) then
            obj_rec = input.ObjectRecognitionResult or input[1].ObjectRecognitionResult
            log("Found ObjectRecognitionResult")
        end
    end

    -- === License Type ===
    if obj_rec and obj_rec.identity then
        result.LicenseType = obj_rec.identity.identifier or "UNKNOWN"
        result.LicenseConfidence = obj_rec.identity.confidence or 0
        log("License Type: " .. result.LicenseType)
    else
        log("WARNING: Could not find License Type (ObjectRecognition)")
    end

    -- === ACT DL ===
    if act_ocr then
        result.ACT = {
            Number     = act_ocr.text or "",
            Confidence = act_ocr.confidence or 0,
            Region     = act_ocr.region
        }
        log("ACT OCR: '" .. result.ACT.Number .. "' (Conf: " .. tostring(result.ACT.Confidence) .. ")")
    else
        log("No ACT OCR found")
    end

    -- === NSW DL ===
    if nsw_ocr then
        result.NSW = {
            Number     = nsw_ocr.text or "",
            Confidence = nsw_ocr.confidence or 0,
            Region     = nsw_ocr.region
        }
        log("NSW OCR: '" .. result.NSW.Number .. "' (Conf: " .. tostring(result.NSW.Confidence) .. ")")
    else
        log("No NSW OCR found")
    end

    -- === QLD DL ===
    if qld_ocr then
        result.QLD = {
            Number     = qld_ocr.text or "",
            Confidence = qld_ocr.confidence or 0,
            Region     = qld_ocr.region
        }
        log("QLD OCR: '" .. result.QLD.Number .. "' (Conf: " .. tostring(result.QLD.Confidence) .. ")")
    else
        log("No QLD OCR found")
    end

    -- === TAS DL ===
    if tas_ocr then
        result.TAS = {
            Number     = tas_ocr.text or "",
            Confidence = tas_ocr.confidence or 0,
            Region     = tas_ocr.region
        }
        log("TAS OCR: '" .. result.TAS.Number .. "' (Conf: " .. tostring(result.TAS.Confidence) .. ")")
    else
        log("No TAS OCR found")
    end

    result.SourceFile = input.SourceFile or input.source or ""
    result.Timestamp = os.date("%Y-%m-%d %H:%M:%S")

    log("=== [Lua Combine] Finished ===")
    return { DriverLicence = result }
end