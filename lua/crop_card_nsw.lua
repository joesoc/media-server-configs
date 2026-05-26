-- crop_card_nsw.lua
-- Computes the full NSW Driver Licence card bounding box from the
-- ObjectRecognition feature boundary, with tunable padding constants.
--
-- The ObjectRecognition feature covers only the card badge/logo strip
-- (~22 % of card height), so lh * CARD_H_FACTOR extrapolates to the
-- full card height.  Adjust the constants below to tighten or loosen
-- the crop without touching any other pipeline file.

local PAD_LEFT_FRAC  = 0.62   -- extend left from feature-left  (fraction of feature width)
local PAD_TOP_FRAC   = 0.10   -- extend up   from feature-top   (fraction of feature height)
local CARD_W_FACTOR  = 3.80   -- total card width  as multiple of feature width
local CARD_H_FACTOR  = 6.00   -- total card height as multiple of feature height

function rectangle(r)
    log("=== crop_card_nsw: called ===")

    local obj = r.ObjectRecognitionResult
             or r.ObjectRecognitionResultAndImage
             or r.ObjectRecognitionResultAndSource
    if not obj then
        log("ERROR: no ObjectRecognitionResult found in record")
        return nil
    end

    local boundary = obj.boundary or obj.region
    if not boundary or not boundary.point then
        log("ERROR: no boundary points found")
        return nil
    end

    local min_x, min_y =  1e9,  1e9
    local max_x, max_y = -1e9, -1e9
    for _, p in ipairs(boundary.point) do
        min_x = math.min(min_x, p.x)
        min_y = math.min(min_y, p.y)
        max_x = math.max(max_x, p.x)
        max_y = math.max(max_y, p.y)
    end

    local lw = max_x - min_x   -- feature width  (horizontal span of detected badge)
    local lh = max_y - min_y   -- feature height (vertical  span of detected badge)

    local left   = math.max(0, math.floor(min_x - lw * PAD_LEFT_FRAC))
    local top    = math.max(0, math.floor(min_y - lh * PAD_TOP_FRAC))
    local width  = math.floor(lw * CARD_W_FACTOR)
    local height = math.floor(lh * CARD_H_FACTOR)

    log(string.format("crop_card_nsw  feature: lw=%d lh=%d", lw, lh))
    log(string.format("crop_card_nsw  card ROI: L:%d T:%d W:%d H:%d", left, top, width, height))

    return {{ left=left, top=top, width=width, height=height, label="NSW_DL_Card" }}
end
