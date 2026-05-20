-- do Identifiers for records match?

function getIdentifier(record)
	if record.IdentityData ~= nil then
		return record.IdentityData.identifier
	else
		return nil
	end
end

function pred(record0, ...)
    local firstIdentity = getIdentifier(record0)
	log(firstIdentity)
    for key,value in pairs{...} do
        log(getIdentifier(value))
        if firstIdentity ~= getIdentifier(value) then return false end
    end
    return true
end