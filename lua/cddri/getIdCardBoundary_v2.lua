function rectangle(record)

  -- Extract template values
  local anchor = {}
  local id_h = 0
  local id_w = 0

  for key, value in pairs(record.IdentityData.metadata) do

    if key == "AnchorBoxPixels" then
      local j = 0
      for token in string.gmatch(value, "%S+") do
        j = j + 1
        anchor[j] = tonumber(token)
        if not anchor[j] then break end
      end
    end

    if key == "IDHeightPixels" then
      id_h = tonumber(value)
    end

    if key == "IDWidthPixels" then
      id_w = tonumber(value)
    end

  end

  if not anchor[1] or not anchor[2] or not anchor[3] or not anchor[4] then
    return nil
  end
 
  --Template ratios (anchor relative to full ID layout) 

  local anchor_x_ratio = anchor[1] / id_w
  local anchor_y_ratio = anchor[2] / id_h
  local anchor_w_ratio = anchor[3] / id_w
  local anchor_h_ratio = anchor[4] / id_h

  --Detected anchor in image space
  
  local det = record.RegionData

  local det_w = det.width
  local det_h = det.height

  --Scale factor from template to image 
  
  local scale_x = det_w / (anchor_w_ratio * id_w)
  local scale_y = det_h / (anchor_h_ratio * id_h)
  
  --Reconstruct full ID card
  
  local id_width_px  = id_w * scale_x
  local id_height_px = id_h * scale_y

  local left = det.left - anchor_x_ratio * id_width_px
  local top  = det.top  - anchor_y_ratio * id_height_px

  return {
    left = math.floor(left),
    top = math.floor(top),
    width = math.floor(id_width_px),
    height = math.floor(id_height_px)    
  }

end