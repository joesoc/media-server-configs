-- determine if face position (record1) is inside top half of person location (record0)
function pred(record0, record1)
	local person = record0.RectangleData
	local face = record1.FaceData.region
	return face.left >= person.left and 
	       face.left+face.width < person.left+person.width and
	       face.top >= person.top and
	       face.top+face.height < person.top+person.height / 2
end
