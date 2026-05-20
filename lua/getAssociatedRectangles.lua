-- create new rectangles relative to recognised item's region
-- new coordinates are calculated relative to input region, and using its identity's
-- metadata fields whose keys start with "ROI". Value format is <left> <top> <width> <height>
-- e.g. if the value is "0.5 0 0.5 1", then the region returned will be the right half of the input's region
function rectangle(record)
    local w = record.RegionData.width
    local h = record.RegionData.height

    local output = {}
    local i = 0

    for key,value in pairs(record.IdentityData.metadata) do
        log(key, value)
        if string.find(key, "^ROI") then
            local roi = {}
            local j = 0

            for token in string.gmatch(value, "%S+") do
                j = j + 1
                roi[j] = tonumber(token)
                if not roi[j] then break end
            end
            log(i+1, roi)
            if roi[4] then
                i = i + 1
                output[i] = { left = record.RegionData.left + w * roi[1], top = record.RegionData.top + h * roi[2], width = w * roi[3], height = h * roi[4] }
            end
        end
    end

    return output
end
