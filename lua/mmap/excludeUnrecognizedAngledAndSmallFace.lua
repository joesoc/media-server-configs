-- returns true if the FaceRecognitionResultAndImage within record has an identity with an identifier
-- (i.e. if the result is a recognition not just a detection)
-- and if the face is looking towards camera
-- and if the face region is at least 200 pixels wide
function pred(record)
  return (record.FaceRecognitionResultAndImage.identity.identifier and
          record.FaceRecognitionResultAndImage.face.outofplaneanglex ~= 90 and
          record.FaceRecognitionResultAndImage.face.outofplaneanglex ~= -90 and
          record.FaceRecognitionResultAndImage.face.region.width >= 200)
end