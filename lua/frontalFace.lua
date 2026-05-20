-- return if face is forward-facing (i.e. non-profile) and mostly within image
function pred(record)
	local oopangle = record.FaceData.outofplaneanglex
	return oopangle ~= 90 and oopangle ~= -90 and record.FaceData.percentageinimage > 95
end
