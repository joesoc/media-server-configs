function pred(record)
  local conf = record.OCRResultAndImage.confidence;
  return conf >= 91
end