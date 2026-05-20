function draw(record)
    -- No logs, no text, just draw the boxes

    -- Draw ObjectRecognition bounding polygon in green
    local result = record.ObjectRecognitionResultAndImage
    if result and result.boundary and result.boundary.point then
        local points = result.boundary.point
        local green = rgb(0, 255, 0)
        if #points >= 4 then
            for i = 1, #points do
                local p1 = points[i]
                local p2 = points[(i % #points) + 1]
                drawLine(math.floor(p1.x), math.floor(p1.y), math.floor(p2.x), math.floor(p2.y), 2, green)
            end
        end
    end

    -- Draw OCR region rectangle in red (setrectangle uses RegionData or RectangleData)
    local r = record.RegionData or record.RectangleData
    if r then
        local red = rgb(255, 0, 0)
        drawRectangle({
            left = math.floor(r.left),
            top = math.floor(r.top),
            width = math.floor(r.width),
            height = math.floor(r.height)
        }, 2, red)
    end
end