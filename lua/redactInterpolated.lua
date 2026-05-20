borderfactor = 0.1 --add a border of this proportion when redacting
relextrapolatecutoff = 4 --don't extrapolate more than this times far-near timediff
absextrapolatecutoff = 1000000 --one second

function expandRectangle(rect, expansion)
    borderw = math.floor(rect.width * borderfactor)
    borderh = math.floor(rect.height * borderfactor)
    return { left = rect.left - borderw, top = rect.top - borderh, width = rect.width + 2 * borderw, height = rect.height + 2 * borderh }
end

function redact(rect)
	fillRectangle(expandRectangle(rect), rgb(0, 0, 0)) -- black
end

function getSourcePos(record)
	if record.timestamp ~= nil then
		return tonumber(record.timestamp.startTime)
	elseif record.pageNumber ~= nil then
		return tonumber(record.pageNumber)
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

	handleResult = function(self, id, srcPos, result)
					-- If the result is the first for this ID, create a new toDraw record
                    if (not self.toDraw[id.uuid]) then
						self.toDraw[id.uuid] = { records = {}, prerecords = {}, postrecords = {} }
					end                   
                    if (srcPos < self.frameTime) then
                        table.insert(self.toDraw[id.uuid].prerecords, {record = result, srcPos = srcPos})
                    elseif (srcPos > self.frameTime) then
                        table.insert(self.toDraw[id.uuid].postrecords, {record = result, srcPos = srcPos})
                    else                    
                        table.insert(self.toDraw[id.uuid].records, {record = result})
                    end
				end,
             
	-- Descend through the combined record, searching for results. Record all detections for each ID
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
						if (record.RegionData and record.UUIDData) then
							self:handleResult(record.UUIDData, srcPos, record.RegionData)
						end
					end
				end,

	-- draw all of the found results
	drawAll = function(self)
				local function draw(records)
					for i,record in pairs(records) do
						redact(record.record)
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
                    redact(newrect)
                end
                
                --extrapolate from near to current based on far to near
                local function drawExtrapolated(far,near,fntime,nctime)
                    if nctime > absextrapolatecutoff then return end
                    if nctime > relextrapolatecutoff * fntime then return end
                    width = near.width --don't extrapolate width and height in case they go non-positive
                    height = near.height
                    farx = far.left + far.width * 0.5
                    fary = far.top + far.height * 0.5
                    nearx = near.left + near.width * 0.5
                    neary = near.top + near.height * 0.5
                    timefactor = nctime / fntime
                    currx = (nearx - farx) * timefactor + nearx
                    curry = (neary - fary) * timefactor + neary
                    left = currx - width * 0.5
                    top = curry - height * 0.5
                    newrect = {left=left, top=top, width=width, height=height}
                    redact(newrect)
                end


				for id,records in pairs(self.toDraw) do
					draw(records.records)
                    if (#records.records == 0) then    
                        -- No results from this frame, interpolate from before and after if possible
                        pre = self.toDraw[id].prerecords
                        post = self.toDraw[id].postrecords
                        table.sort(pre, function(a,b) return a.srcPos < b.srcPos end)--ensure in order from earliest to latest
                        table.sort(post, function(a,b) return a.srcPos < b.srcPos end)
                        if(#pre > 0 and #post > 0) then
                            drawInterpolated(pre[#pre], post[1])--interpolate between last record before this frame and first record after this frame
                        elseif(#pre > 1) then
                            --Extrapolate from before if possible, to redact the few frames after face last detected
                            timediff1 = pre[#pre].srcPos - pre[#pre-1].srcPos
                            timediff2 = self.frameTime - pre[#pre].srcPos
                            drawExtrapolated(pre[#pre-1].record,pre[#pre].record,timediff1,timediff2)
                        elseif(#post > 1) then
                            --Extrapolate from after if possible, to redact the few frames before face first detected
                            timediff1 = post[2].srcPos - post[1].srcPos
                            timediff2 = post[1].srcPos - self.frameTime
                            drawExtrapolated(post[2].record,post[1].record,timediff1,timediff2)                           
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
