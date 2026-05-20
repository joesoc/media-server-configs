-- returns whether record has an identity which is marked as unknown
function pred(record)
	return record.IdentityData.identifier == nil
end
