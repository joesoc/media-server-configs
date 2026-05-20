function getSourcePos(record)
	if record.timestamp ~= nil then
		return tonumber(record.timestamp.startTime)
	elseif record.pageNumber ~= nil then
		return tonumber(record.pageNumber)
	else
		return nil
	end
end

function getHex(str, index)
    val = string.byte(str, index)
    val = val - 48
    if val > 10 then val = val - 39 end
    return val
end

function getColourForId(record)
    uuid = record.UUIDData.uuid
    c1 = getHex(uuid,1) * 16 + getHex(uuid,2)
    c2 = getHex(uuid,3) * 16 + getHex(uuid,4)
    c3 = getHex(uuid,5) * 16 + getHex(uuid,6)
    return rgb(c1,c2,c3)
end

-- Class to accumulate results deduplicating multiple results with same ID by choosing the one with time closest to the time of the current frame
ResultsProcessor = {
	lineThickness = 4,  -- line thickness to draw the results with
	colours = {         -- colours for each analysis type
		ocr = rgb(0, 0, 255), -- blue
		numberPlate = rgb(0, 255, 0), -- lime
		demographic = {
			male = rgb(255, 128, 0), -- orange
			female = rgb(64, 0, 128), -- purple
			unknown = rgb(128, 128, 128) }, -- grey
		faceRecognition = {
			recognized = rgb(144, 238, 144), -- light green
			unknown = rgb(173, 216, 230)}, -- light blue
		faceDetection = rgb(255,255,255), -- white
		objectRecognition = rgb(0, 128, 128), -- teal
		objectDetection = rgb(128, 0, 0), -- maroon
		textDetection = rgb(128, 128, 0), -- olive
		imageComparison = rgb(255,0,0), -- red
		clothing = {
			upper = rgb(154, 205, 50), -- yellow green
			lower = rgb(255, 255, 50), -- yellow
			full = rgb(0, 255, 255) }, -- cyan
		barcode = rgb(255, 0, 255), -- magenta
		sceneAnalysis = {
			path =  rgb(0, 255, 255), -- cyan
			polygon = rgb(255, 0, 255) -- magenta
		},
		alertRegion = {
			path =  rgb(0, 255, 255), -- cyan
			boundingBox = rgb(255, 0, 255) -- magenta
		},
		alertTripWires = {
			pathPreAlert =  rgb(0, 255, 255), -- cyan
			pathPostAlert =  rgb(0, 255, 0), -- green
			boundingBoxAtAlert = rgb(255, 0, 255) -- magenta
		},
		setRectangle = rgb(255, 128, 0) -- orange,
	},
	-- Construct a ResultsProcessor, must provide the time of the current frame as frameTime (e.g. ResultsProcessor:new({frameTime=getSourcePos(record)}))
	new = function(self, obj)
			if not obj.frameTime then
				error("frameTime must be set")
			end

			-- Gather the results in a table, most of them will be keyed by their ID. ImageComparison results have no associated ID, and are stored seperately in obj.comparisonRects
			obj.toDraw = { }

			-- Ensure the returned object has a class of ResultsProcessor
			setmetatable(obj, self)
			self.__index = self
			return obj
		end,

	handleResult = function(self, id, srcPos, shape, result, colour)
					-- If the result is the first for this ID, create a new toDraw record
                    if (not self.toDraw[id.uuid]) then
						self.toDraw[id.uuid] = { records = {}, latestPre = nil, earliestPost = nil }
					end                   
                    -- Store all results from this frame. also store last result before frame and first result after frame in case we need to interpolate
                    if (srcPos < self.frameTime) then
                        if (not self.toDraw[id.uuid].latestPre or srcPos > self.toDraw[id.uuid].latestPre.srcPos) then
                            self.toDraw[id.uuid].latestPre = {record = result, colour = colour, srcPos = srcPos, shape = shape}
                        end
                    elseif (srcPos > self.frameTime) then
                        if (not self.toDraw[id.uuid].earliestPost or srcPos < self.toDraw[id.uuid].earliestPost.srcPos) then
                            self.toDraw[id.uuid].earliestPost = {record = result, colour = colour, srcPos = srcPos, shape = shape}
                        end
                    else                    
                        table.insert(self.toDraw[id.uuid].records, { record = result, colour = colour, shape = shape })
                    end
				end,

	-- Get the correct colour for a DemographicsResult or DemographicsResultAndImage record (displays gender)
	demographicColour = function(self, record)
					local demographic
					if (record.DemographicsResult) then
						demographic = record.DemographicsResult
					elseif (record.DemographicsResultAndImage) then
						demographic = record.DemographicsResultAndImage
					end
					if ('Male' == demographic.gender) then
						return self.colours.demographic.male
					elseif ('Female' == demographic.gender) then
						return self.colours.demographic.female
					else
						return self.colours.demographic.unknown
					end
				end,
	-- Get the correct colour for a ClothingResult or ClothingResultAndImage record (displays clothing region)
	clothingColour = function(self, record)
					local clothing
					if (record.ClothingResult) then
						clothing = record.ClothingResult
					elseif (record.ClothingResultAndImage) then
						clothing = record.ClothingResultAndImage
					end
					if ('Upper' == clothing.regiontype) then
						return self.colours.clothing.upper
					elseif ('Lower' == clothing.regiontype) then
						return self.colours.clothing.lower
					else
						return self.colours.clothing.full
					end
				end,
	-- Get the correct colour for a FaceRecognitionResult or FaceRecognitionResult record (displays recognized or not)
	faceRecognitionColour = function(self, record)
					if (record.IdentityData.identifier) then
						return self.colours.faceRecognition.recognized
					else
						return self.colours.faceRecognition.unknown
					end
				end,              
	-- Descend through the combined record, searching for results. Record all detections for each ID from this frame along with nearest before and after this frame.
	findBestDetections = function(self, record)
					if (record.CombineOperationData) then
						local i = 1
						while (record.CombineOperationData.combinedRecords[i]) do
							self:findBestDetections(record.CombineOperationData.combinedRecords[i])
							i = i + 1
						end
						self:findBestDetections(record.CombineOperationData.record0)
					elseif (record.AndOperationData) then
						local i = 0
						while (record.AndOperationData["record" .. i]) do
							self:findBestDetections(record.AndOperationData["record" .. i])
							i = i + 1
						end
					else
						local srcPos = getSourcePos(record)
						-- OCR: blue
						if (record.OCRResult or record.OCRResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "rectangle", record.RectangleData, self.colours.ocr)
						elseif (record.OCRDetail) then
							local j = 1
							while (record.OCRDetail.character[j]) do
								self:handleResult(record.UUIDData, srcPos, "rectangle", record.OCRDetail.character[j].region, self.colours.ocr)
								j = j + 1
							end
						-- Number Plate: lime
						elseif (record.NumberPlateResult or record.NumberPlateResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "polygon", record.NumberPlateData.readregion, self.colours.numberPlate)
						-- Face demographics: orange (male); purple (female)
						elseif (record.DemographicsResult or record.DemographicsResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "face", record.FaceData, self:demographicColour(record))
						-- Face recognition: light green (recognized); light blue (unrecognized)
						elseif (record.FaceRecognitionResult or record.FaceRecognitionResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "face", record.FaceData, self:faceRecognitionColour(record))
						-- Face detection: white
						elseif (record.FaceResult or record.FaceResultAndImage or record.FaceStateResult or record.FaceStateResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "face", record.FaceData, self.colours.faceDetection)
						-- Object Recognition: teal
						elseif (record.ObjectRecognitionResult or record.ObjectRecognitionResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "polygon", record.PolygonData, self.colours.objectRecognition)
						-- Object Detection: colour by id
						elseif (record.ObjectClassRecognitionResult or record.ObjectClassRecognitionResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "rectangle", record.RectangleData, getColourForId(record))
						-- Alert Stationary: colour by id
						elseif (record.AlertStationaryResult or record.AlertStationaryResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "rectangle", record.RectangleData, getColourForId(record))
						-- Text Detection: olive
						elseif (record.TextDetectionResult or record.TextDetectionResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "rectangle", record.RectangleData, self.colours.textDetection)
						-- Clothing: cyan
						elseif (record.ClothingResult or record.ClothingResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "rectangle", record.RegionData, self:clothingColour(record))
                        -- Person Analysis: red
						elseif (record.PersonAnalysisResult or record.PersonAnalysisResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "rectangle", record.RegionData, self.colours.imageComparison)
						-- Barcode: magenta
						elseif (record.BarcodeResult or record.BarcodeResultAndImage) then
							self:handleResult(record.UUIDData, srcPos, "rectangle", record.RectangleData, self.colours.barcode)
						end
					end
				end,

	-- draw all of the found results
	drawAll = function(self)
				local function draw(records)
					for i,record in pairs(records) do
						if (record.shape == "rectangle") then
							drawRectangle(record.record, self.lineThickness, record.colour)
						elseif (record.shape == "polygon") then
							drawPolygon(record.record, self.lineThickness, record.colour)
						elseif (record.shape == "face") then
							drawEllipse(record.record.ellipse, self.lineThickness, record.colour)
						end
					end
				end
                
                local function drawInterpolatedRectangle(pre, post)
                    proportion2 = (self.frameTime - pre.srcPos) / (post.srcPos - pre.srcPos)
                    proportion1 = 1 - proportion2
                    left = proportion1 * pre.record.left + proportion2 * post.record.left
                    top = proportion1 * pre.record.top + proportion2 * post.record.top
                    width = proportion1 * pre.record.width + proportion2 * post.record.width
                    height = proportion1 * pre.record.height + proportion2 * post.record.height
                    newrect = {left=left, top=top, width=width, height=height}
                    drawRectangle(newrect, self.lineThickness, pre.colour)
                end
                
                local function drawInterpolatedFace(pre, post)
                    proportion2 = (self.frameTime - pre.srcPos) / (post.srcPos - pre.srcPos)
                    proportion1 = 1 - proportion2
                    cx = proportion1 * pre.record.ellipse.center.x + proportion2 * post.record.ellipse.center.x
                    cy = proportion1 * pre.record.ellipse.center.y + proportion2 * post.record.ellipse.center.y
                    a = proportion1 * pre.record.ellipse.a + proportion2 * post.record.ellipse.a
                    b = proportion1 * pre.record.ellipse.b + proportion2 * post.record.ellipse.b
                    angle = proportion1 * pre.record.ellipse.angle + proportion2 * post.record.ellipse.angle
                    newellipse = {a=a, b=b, angle=angle, center={x=cx, y=cy}}
                    drawEllipse(newellipse, self.lineThickness, pre.colour)
                end
                
                local function drawInterpolatedPolygon(pre, post)
                    proportion2 = (self.frameTime - pre.srcPos) / (post.srcPos - pre.srcPos)
                    proportion1 = 1 - proportion2
                    n1 = #pre.record.point
                    n2 = #post.record.point
                    if(n1 == n2) then --assume order of points should match up most of the time
                        newpolygon = {point = {}}
                        for i = 1,n1 do
                            x = pre.record.point[i].x * proportion1 + post.record.point[i].x * proportion2
                            y = pre.record.point[i].y * proportion1 + post.record.point[i].y * proportion2
                            table.insert(newpolygon.point, { x=x, y=y })
                        end
                        drawPolygon(newpolygon, self.lineThickness, pre.colour)
                    else
                        drawPolygon(pre.record, self.lineThickness, pre.colour)
                    end
                end

				for id,records in pairs(self.toDraw) do
					draw(records.records)
                    if (#records.records == 0) then    
                        -- No results from this frame, interpolate from before and after if possible
                        pre = self.toDraw[id].latestPre
                        post = self.toDraw[id].earliestPost
                        if(pre ~= nil and post ~= nil and pre.shape == post.shape) then
                            if(pre.shape == "rectangle") then
                                drawInterpolatedRectangle(pre, post)
                            elseif(pre.shape == "face") then
                                drawInterpolatedFace(pre, post)
                            elseif(pre.shape == "polygon") then
                                drawInterpolatedPolygon(pre, post)
                            end
                        end
                    end
				end
			end
}

function draw(record)
	local resultsProcessor = ResultsProcessor:new({frameTime=getSourcePos(record)})
	resultsProcessor:findBestDetections(record)
	resultsProcessor:drawAll()
end
