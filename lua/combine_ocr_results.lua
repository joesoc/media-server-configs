-- combine_ocr_results.lua
-- Passthrough: accept all combinations (no parentID filtering).
-- The combine engine uses default record matching; all detections pass through.
function pred(...)
    return true
end
