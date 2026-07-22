-- compute_dynamic_region_nsw_on_card.lua
-- Computes the NSW DL Licence Number ROI when the input image is the
-- PHYSICALLY CROPPED card produced by the CropCard_NSW engine.
--
-- Because the card image now starts at (0,0), the number ROI coordinates
-- are simply fractions of the card dimensions -- no card-origin offset needed.
--
-- The card dimension estimates (lw * CARD_W_FACTOR etc.) use the same
-- constants as crop_card_nsw.lua so both scripts agree on card geometry.
--
-- If crop_card_nsw.lua constants change, update the matching constants here.

local PAD_LEFT_FRAC  = 0.62   -- must match crop_card_nsw.lua
local PAD_TOP_FRAC   = 0.10   -- must match crop_card_nsw.lua
local CARD_W_FACTOR  = 3.80   -- must match crop_card_nsw.lua
local CARD_H_FACTOR  = 6.00   -- must match crop_card_nsw.lua

local ROI_LEFT   = 0.00
local ROI_TOP    = 0.36
local ROI_WIDTH  = 0.35
local ROI_HEIGHT = 0.17

function rectangle(r)
    log("=== compute_dynamic_region_nsw_on_card: called ===")

    local obj = r.ObjectRecognitionResult
             or r.ObjectRecognitionResultAndImage
             or r.ObjectRecognitionResultAndSource
    if not obj then
        log("ERROR: no ObjectRecognitionResult found")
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

    local lw = max_x - min_x   -- feature (badge) width
    local lh = max_y - min_y   -- feature (badge) height

    -- Reconstruct card dimensions (same formula as crop_card_nsw.lua)
    local card_width  = lw * CARD_W_FACTOR
    local card_height = lh * CARD_H_FACTOR

    -- Number ROI as fractions of card dimensions.
    -- No card-origin offset because the cropped image starts at (0,0).
    -- top=0.55 skips the "Licence No." label and lands just above the digit row.
    -- width=0.10 tightly covers "99473476" (~250px wide); right edge lands at ~287px.
    -- height=0.12 covers the large bold number without bleeding into "Licence Class".
    local left   = math.floor(card_width  * ROI_LEFT)
    local top    = math.floor(card_height * ROI_TOP)
    local width  = math.floor(card_width  * ROI_WIDTH)
    local height = math.floor(card_height * ROI_HEIGHT)

    log(string.format("nsw_on_card num ROI: L:%d T:%d W:%d H:%d (card W:%d H:%d)",
        left, top, width, height, math.floor(card_width), math.floor(card_height)))

    return {{ left=left, top=top, width=width, height=height, label="NSW_DL_Licence_Number" }}
end
