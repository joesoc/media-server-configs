-- filter_nsw_number.lua
-- Passes only OCR result records whose text contains 8+ consecutive digits.
-- NSW DL numbers are always exactly 8 digits with no spaces.
-- Card numbers and dates have spaces, so their longest digit run is <= 4.
function pred(rec)
    local ocr = rec.OCRResult
    if not ocr then return false end
    local text = ocr.text or ""
    local found = string.match(text, "%d%d%d%d%d%d%d%d") ~= nil
    if found then
        log("filter_nsw_number: PASSED text='" .. text .. "'")
    end
    return found
end
