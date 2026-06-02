-- compute_dynamic_region_nsw_dl_name.lua
-- Computes the OCR ROI for the NSW DL Name field.
-- Input image is the PHYSICALLY CROPPED card produced by CropCard_NSW,
-- so coordinates are simple fractions of card dimensions (origin = 0,0).
--
-- The cardholder name (e.g. "Jack MCCRAW", "Daenerys TARGARYEN") sits in the
-- upper-left section of the card, immediately below the yellow banner.
-- The layout is:
--
--   ┌─────────────────────────────────────────┐
--   │  Driver Licence / New South Wales       │  ← yellow banner (~0-19% height)
--   │  Daenerys TARGARYEN                     │  ← name (~19-27%)
--   │  22 THE NORTH            [waratah]      │  ← address line 1 (~27-38%)
--   │  WINTERFELL NSW 2000     [flower]       │  ← address line 2 (~38-49%)
--   │  Licence No.   Donor                    │  ← licence row (~49-63%)
--   │  ┌─── Date of Birth ───┬─ Expiry Date ─┐│  ← lower panel (~84-99%)
--   └─────────────────────────────────────────┘
--
-- Card dimensions are reconstructed from the ObjectRecognition feature
-- boundary using the same constants as crop_card_nsw.lua.
-- Update constants here if crop_card_nsw.lua constants change.
--
-- IMPORTANT — coordinate space
-- The crop left-edge is clamped to 0 when the feature is near the image edge,
-- so the ACTUAL cropped card is narrower than lw*CARD_W_FACTOR.  All ROI
-- fractions below are fractions of the RECONSTRUCTED card width/height
-- (lw*3.80 × lh*6.00), NOT of the actual image pixel dimensions.
-- For NSW-DL.png the actual card is 1473×950 px vs reconstructed 2618×990 px.
-- ROI fractions were derived from measured pixel positions across three cards:
--   NSW-DL.png (lw≈690), NSW-DL-Test.png (lw≈367), Sample DL 2.jpg (lw≈463).

local CARD_W_FACTOR = 3.80   -- must match crop_card_nsw.lua
local CARD_H_FACTOR = 6.00   -- must match crop_card_nsw.lua

-- Name ROI (fractions of RECONSTRUCTED card, see note above).
-- Single-line name block: below the yellow banner, above the address rows.
-- ROI_TOP=0.18 positions just below the banner (~19% of card height).
-- ROI_HEIGHT=0.10 covers the full name text line with headroom.
-- ROI_WIDTH=0.27 is wide enough to capture long names such as
-- "Daenerys TARGARYEN" (~35% of actual card width on average) while
-- staying clear of the "Card Number" panel on the right half of the card.
-- NOTE: on some cards the banner bottom edge falls within the ROI causing a
-- leading "." artefact; this is stripped in the XSL via translate/normalize-space.
local ROI_LEFT   = 0.00
local ROI_TOP    = 0.18
local ROI_WIDTH  = 0.27
local ROI_HEIGHT = 0.10

function rectangle(r)
    log("=== compute_dynamic_region_nsw_dl_name: called ===")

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

    local lw = max_x - min_x
    local lh = max_y - min_y

    -- Reconstruct card dimensions (same formula as crop_card_nsw.lua).
    -- The cropped card image starts at (0,0) so no origin offset is needed.
    local card_width  = lw * CARD_W_FACTOR
    local card_height = lh * CARD_H_FACTOR

    local left   = math.floor(card_width  * ROI_LEFT)
    local top    = math.floor(card_height * ROI_TOP)
    local width  = math.floor(card_width  * ROI_WIDTH)
    local height = math.floor(card_height * ROI_HEIGHT)

    -- Clamp to non-negative (defensive — card is already origin-zero)
    if left < 0 then left = 0 end
    if top  < 0 then top  = 0 end

    log(string.format("nsw_dl_name ROI: L:%d T:%d W:%d H:%d (card W:%d H:%d)",
        left, top, width, height, math.floor(card_width), math.floor(card_height)))

    return {{ left=left, top=top, width=width, height=height, label="NSW_DL_Name" }}
end
