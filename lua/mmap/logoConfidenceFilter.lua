function pred(record)
  return record.ObjectRecognitionResultAndImage.identity.confidence >= 85
end