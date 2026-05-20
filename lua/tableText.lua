-- Accepts two records, one OCRTableResult and one OCRResult (in either order), returns if the OCRResult belongs to the table
function pred(record0, record1)
	if record0.OCRTableResult then
		return record0.OCRTableResult.block == record1.OCRResult.block
	else
		return record0.OCRResult.block == record1.OCRTableResult.block
	end
end
