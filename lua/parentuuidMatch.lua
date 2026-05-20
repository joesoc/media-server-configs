-- does UUID of parentRecord match either ParentID or UUID of childRecord?

function pred(parentRecord, childRecord)
	if parentRecord.UUIDData == nil then
		return false
	end
	local parentUuid = parentRecord.UUIDData.uuid
	if childRecord.ParentIDData and childRecord.ParentIDData.uuid == parentUuid then
		return true
	elseif childRecord.UUIDData and childRecord.UUIDData.uuid == parentUuid then
		return true
	elseif childRecord.AndOperationData then
		local i = 1
		while (childRecord.AndOperationData[i]) do
			if pred(parentRecord, childRecord.AndOperationData[i]) then return true end
			i = i + 1
		end
		return false
	else
		return false
	end
end
