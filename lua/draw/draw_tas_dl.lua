-- draw_tas_dl.lua
-- Draw debug overlays for Tasmania Driver's License processing

function draw(record)
    -- 1. Draw the computed OCR region rectangle (from setrectangle) in cyan
    local rect = record.RectangleData or record.RegionData
    if rect then
        drawRectangle(
            {left = math.floor(rect.left), top = math.floor(rect.top),
             width = math.floor(rect.width), height = math.floor(rect.height)},
            4, rgb(0, 200, 220)  -- thick cyan border = OCR region
        )
        local label = (type(rect.label) == "string" and rect.label) or "TAS DL"
        local tx = math.max(5, math.floor(rect.left))
        local ty = math.max(25, math.floor(rect.top) - 30)
        drawText(label, tx, ty, "DejaVuSans", 20, rgb(0, 0, 0), rgb(0, 200, 220))
    end

    -- 2. Draw the ObjectRecognition bounding polygon (dark blue)
    local obj = record.ObjectRecognitionResultAndImage or record.ObjectRecognitionResult
    if obj and obj.boundary and obj.boundary.point then
        local points = obj.boundary.point
        for i = 1, #points do
            local p1 = points[i]
            local p2 = points[(i % #points) + 1]
            drawLine(math.floor(p1.x), math.floor(p1.y),
                     math.floor(p2.x), math.floor(p2.y),
                     2, rgb(0, 0, 160))  -- dark blue = DL detection
        end
        local identifier = (obj.identity and obj.identity.identifier) or obj.name or "TAS_DL"
        local confidence = (obj.identity and obj.identity.confidence) or 0
        local label = string.format("%s %.0f%%", identifier, confidence)
        local px = math.max(5, math.floor(points[1].x))
        local py = math.max(25, math.floor(points[1].y) - 30)
        drawText(label, px, py, "DejaVuSans", 20, rgb(255, 255, 255), rgb(0, 0, 120))
    end

    -- 3. Draw OCR result text if available
    if record.OCRResult and rect then
        local text = record.OCRResult.text or ""
        local tx2 = math.max(5, math.floor(rect.left))
        local ty2 = math.max(25, math.floor(rect.top + rect.height + 5))
        drawText("OCR: " .. text, tx2, ty2, "DejaVuSans", 20, rgb(255, 255, 255), rgb(0, 140, 160))
    end
end
