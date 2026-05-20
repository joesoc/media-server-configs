
function getHex(str, index)
    val = string.byte(str, index)
    val = val - 48
    if val > 10 then val = val - 39 end
    return val
end

function getSourcePos(record)
	if record.timestamp ~= nil then
		return tonumber(record.timestamp.startTime)
	else
		return nil
	end
end

-- Class to accumulate results deduplicating multiple results with same ID by choosing the one with time closest to the time of the current frame
ResultsProcessor = {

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


	handleResult = function(self, id, srcPos, result, colour)
					if (not self.toDraw[id.uuid]) then
						self.toDraw[id.uuid] = { records = {}, latestPre = nil, earliestPost = nil }
					end
                    if (srcPos < self.frameTime) then
                        if (not self.toDraw[id.uuid].latestPre or srcPos > self.toDraw[id.uuid].latestPre.srcPos) then
                            self.toDraw[id.uuid].latestPre = {record = result, colour = colour, srcPos = srcPos}
                        end
                    elseif (srcPos > self.frameTime) then
                        if (not self.toDraw[id.uuid].earliestPost or srcPos < self.toDraw[id.uuid].earliestPost.srcPos) then
                            self.toDraw[id.uuid].earliestPost = {record = result, colour = colour, srcPos = srcPos}
                        end
                    else                    
                        table.insert(self.toDraw[id.uuid].records, { record = result, colour = colour })
                    end
				end,


	-- Descend through the combined record, searching for results.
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
						if (record.ObjectClassRecognitionResult or record.ObjectClassRecognitionResultAndImage) then
                            identifier = record.ClassificationData.identifier
                            colour = rgb(128,0,0)
                            uuid = record.UUIDData.uuid
                            c1 = getHex(uuid,1) * 16 + getHex(uuid,2)
                            c2 = getHex(uuid,3) * 16 + getHex(uuid,4)
                            c3 = getHex(uuid,5) * 16 + getHex(uuid,6)
                            colour = rgb(c1,c2,c3)
							self:handleResult(record.UUIDData, srcPos, record.RectangleData, colour)
						end
					end
				end,

	-- draw all of the found results
	drawAll = function(self)
				local function draw(records)
					for i,record in pairs(records) do
						drawRectangle(record.record, 4, record.colour)
					end
				end
                
                local function drawInterpolated(pre, post)
                    proportion2 = (self.frameTime - pre.srcPos) / (post.srcPos - pre.srcPos)
                    proportion1 = 1 - proportion2
                    left = proportion1 * pre.record.left + proportion2 * post.record.left
                    top = proportion1 * pre.record.top + proportion2 * post.record.top
                    width = proportion1 * pre.record.width + proportion2 * post.record.width
                    height = proportion1 * pre.record.height + proportion2 * post.record.height
                    newrect = {left=left, top=top, width=width, height=height}
                    drawRectangle(newrect, 4, pre.colour)
                end
                
                for id,records in pairs(self.toDraw) do
					draw(records.records)
                    if (#records.records == 0) then    
                        -- No results from this frame, interpolate from before and after if possible
                        pre = self.toDraw[id].latestPre
                        post = self.toDraw[id].earliestPost
                        if(pre ~= nil and post ~= nil) then
                            drawInterpolated(pre, post)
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