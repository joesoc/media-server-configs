function expandRectangle(rect, expansion)
    return { left = rect.left - expansion, top = rect.top - expansion, width = rect.width + 2 * expansion, height = rect.height + 2 * expansion }
end

function redact(record)
	if (record.RegionData) then
            fillRectangle(expandRectangle(record.RegionData, 1), rgb(0, 0, 0)) -- black
	end
end

function draw(record)
	if (record.CombineOperationData) then
		local i = 1
		while (record.CombineOperationData.combinedRecords[i]) do
			redact(record.CombineOperationData.combinedRecords[i])
			i = i + 1
		end
		redact(record.CombineOperationData.record0)
	elseif (record.AndOperationData) then
		local i = 0
		while (record.AndOperationData["record" .. i]) do
			redact(record.AndOperationData["record" .. i])
			i = i + 1
		end
	else
		redact(record)
	end
end
