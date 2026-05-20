-- return whether record has a known identity
function pred(record)
	return record.IdentityData.identifier ~= nil
end
