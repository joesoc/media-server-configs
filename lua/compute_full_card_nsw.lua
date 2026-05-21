-- compute_full_card_nsw.lua
-- Returns the full NSW card bounding box from the ObjectRecognition boundary.
-- Used as a pass-through setrectangle to ensure the image is properly attached
-- before full-card OCR runs (ResultWithSource requires image from setrectangle chain).

function rectangle(r)
    log("=== compute_full_card_nsw: called ===")
    local obj_rec = r.ObjectRecognitionResult
                 or r.ObjectRecognitionResultAndImage
                 or r.ObjectRecognitionResultAndSource
    if not obj_rec then
        log("ERROR: no ObjectRecognitionResult* found in record")
        return nil
    end

    -- Cover the full image so full-card OCR finds all text blocks
    local img_w = (obj_rec.image and obj_rec.image.width)  or 9999
    local img_h = (obj_rec.image and obj_rec.image.height) or 9999

    local roi = {
        left   = 0,
        top    = 0,
        width  = img_w,
        height = img_h,
        label  = "NSW_Full_Card"
    }

    log(string.format("Full card ROI: L:%d T:%d W:%d H:%d",
        roi.left, roi.top, roi.width, roi.height))

    return { roi }
end
