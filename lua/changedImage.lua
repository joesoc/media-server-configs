-- return whether any significant change to image was detected
function pred(record)
	return record.ImageComparisonResultAndImage.imageChangeScore > 10
end
