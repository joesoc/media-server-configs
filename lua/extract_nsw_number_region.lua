-- extract_nsw_number_region.lua
-- Receives each OCR block record from the full-card Pass 1 OCR.
-- Looks for a block whose text contains 8+ consecutive digits — that is
-- the NSW licence number (always 8 digits, no spaces).
-- Other digit strings on the card (card number, dates) have spaces so their
-- longest consecutive run is <= 4 digits.
-- When matched, returns the block's bounding box (+ small padding) as the
-- tight ROI for Pass 2 digit-only OCR.

local MIN_CONSECUTIVE_DIGITS = 8

function rectangle(r)
    local ocr = r.OCRResult
    if not ocr then return nil end

    local text = ocr.text or ""

    -- Match 8 or more consecutive digits
    local digits = string.match(text, "%d%d%d%d%d%d%d%d+")
    if not digits then return nil end

    local region = ocr.region
    if not region then
        log("8-digit match '" .. digits .. "' but no region data")
        return nil
    end

    log(string.format("NSW number block: '%s' -> digits '%s' at L:%d T:%d W:%d H:%d conf:%d",
        text, digits, region.left, region.top, region.width, region.height,
        ocr.confidence or -1))

    -- Small padding so OCR has breathing room at the edges
    local pad = math.max(2, math.floor(region.height * 0.08))

    local roi = {
        left   = math.max(0, region.left - pad),
        top    = math.max(0, region.top  - pad),
        width  = region.width  + pad * 2,
        height = region.height + pad * 2,
        label  = "NSW_Digit_Block"
    }

    log(string.format("[Pass2 ROI] L:%d T:%d W:%d H:%d",
        roi.left, roi.top, roi.width, roi.height))

    return { roi }
end
