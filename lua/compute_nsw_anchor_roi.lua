-- compute_nsw_anchor_roi.lua
-- Pass 2 of two-pass NSW OCR.
-- Called once per OCR result record from the wide-strip Pass 1 OCR
-- (which runs digit-only CharacterTypes).
--
-- Strategy: select the OCR block whose digit content has >= 7 characters.
-- NSW DL numbers are always 8 digits; dates produce shorter blocks.
-- Return the EXACT bounding box of that block (with small padding) as the
-- tight Pass-2 ROI so OCR re-runs on the precise number region.

local MIN_DIGITS = 7  -- NSW numbers are 8 digits; 7 guards single-char misread

function rectangle(r)
    local ocr = r.OCRResult
    if not ocr then return nil end

    local raw    = ocr.text or ""
    -- Strip everything that isn't a digit to count only digit characters
    local digits = raw:gsub("%D", "")

    log(string.format("Pass2 candidate: '%s' (%d digits)", raw, #digits))

    if #digits < MIN_DIGITS then return nil end

    local region = ocr.region
    if not region then
        log("Digit block matched but no region data")
        return nil
    end

    log(string.format("Digit anchor: '%s' at L:%d T:%d W:%d H:%d",
        raw, region.left, region.top, region.width, region.height))

    -- Add a small padding so OCR has a pixel or two of breathing room
    local pad = math.max(2, math.floor(region.height * 0.08))

    local number_roi = {
        left   = math.max(0, region.left - pad),
        top    = math.max(0, region.top - pad),
        width  = region.width + pad * 2,
        height = region.height + pad * 2,
        label  = "NSW_Licence_Number_P2"
    }

    log(string.format("[Pass2 ROI] L:%d T:%d W:%d H:%d",
        number_roi.left, number_roi.top, number_roi.width, number_roi.height))

    return { number_roi }
end
