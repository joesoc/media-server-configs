-- returns the angle required to rotate a face upright (in degrees)
function getAngle(record)
	return -record.FaceData.ellipse.angle
end
