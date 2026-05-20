-- compare recognition results coming from the same face. Reject lower confidence results, and also top result if its confidence is too close to another

threshold = 85 -- relative confidence rejection threshold

function pred(record0, record1)
        if record0.UUIDData.uuid ~= record1.UUIDData.uuid then
            return false -- different faces, so do not apply filtering 
        end
	local id0 = record0.IdentityData
        local id1 = record1.IdentityData
        if id0.identifier == nil then
            return true -- unknown identity, so remove
        elseif id0.identifier == id1.identifier and id0.database == id1.database then
            return false -- do not compare a result to itself
        else
            return threshold*id0.confidence < 100*id1.confidence -- compare confidences
        end
end
