-- compute_dynamic_region_nsw_dl_expiry.lua
-- Computes the OCR ROI for the NSW DL Expiry Date field.
-- Input image is the PHYSICALLY CROPPED card produced by CropCard_NSW,
-- so coordinates are simple fractions of card dimensions (origin = 0,0).
--
-- The Expiry Date ("28 MAY 2034") sits in the lower-right blue panel,
-- to the right of the "Date of Birth" panel.  The layout is:
--
--   ┌─────────────────────────────────────────┐
--   │  Driver Licence / New South Wales       │  ← yellow banner (~0-19% height)
--   │  Name / Address / Licence No.           │  ← card body
--   │  ┌─── Date of Birth ───┬─ Expiry Date ─┐│  ← lower panel (~84-99% height)
--   │  │  28 DEC 1975        │  28 MAY 2034  ││
--   │  └─────────────────────┴───────────────┘│
--   └─────────────────────────────────────────┘
--
-- Card dimensions are reconstructed from the ObjectRecognition feature
-- boundary using the same constants as crop_card_nsw.lua / compute_dynamic_region_nsw_on_card.lua.
-- Update constants here if crop_card_nsw.lua constants change.
--
-- IMPORTANT — coordinate space
-- The crop left-edge is clamped to 0 when the feature is near the image edge,
-- so the ACTUAL cropped card is narrower than lw*CARD_W_FACTOR.  All ROI
-- fractions below are fractions of the RECONSTRUCTED card width/height
-- (lw*3.80 × lh*6.00), NOT of the actual image pixel dimensions.
-- For NSW-DL.png the actual card is 1473×950 px vs reconstructed 2618×990 px.
-- ROI fractions were derived from measured pixel positions in the 1473×950 card
-- and divided by the reconstructed dimensions.

local CARD_W_FACTOR = 3.80   -- must match crop_card_nsw.lua
local CARD_H_FACTOR = 6.00   -- must match crop_card_nsw.lua

-- Expiry Date ROI (fractions of RECONSTRUCTED card, see note above).
-- Blue expiry panel: actual x=1160-1472, y=737-936 in the 1473×950 cropped card.
-- ROI targets the large date text only (below the "Expiry Date" label).
-- ROI_TOP=0.86 positions the top edge just below the label line and below
-- any watermark/name text that appeared above the blue panel in some cards
-- (e.g. diagonal "Junhong ZHONG" stamp in Sample DL 2).
-- ROI_WIDTH=0.18 extends the right edge to reach "12 DEC 2023" in the
-- smallest card image (Sample DL 2, 1058px wide); right/bottom overflow for
-- larger cards is clamped by MediaServer to the image boundary.
local ROI_LEFT   = 0.42
local ROI_TOP    = 0.86
local ROI_WIDTH  = 0.18
local ROI_HEIGHT = 0.15

function rectangle(r)
    log("=== compute_dynamic_region_nsw_dl_expiry: called ===")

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
    if left   < 0 then left   = 0 end
    if top    < 0 then top    = 0 end

    log(string.format("nsw_dl_expiry ROI: L:%d T:%d W:%d H:%d (card W:%d H:%d)",
        left, top, width, height, math.floor(card_width), math.floor(card_height)))

    return {{ left=left, top=top, width=width, height=height, label="NSW_DL_Expiry" }}
end
