-- returns true if the FaceRecognitionResultAndImage within record has an identity with an identifier
-- i.e. if the result is a recognition not just a detection
function pred(record)
  return record.FaceRecognitionResultAndImage.identity.identifier
end