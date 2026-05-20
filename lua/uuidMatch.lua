-- do UUIDs of records match?

function pred(record0, ...)
    local firstUuid = record0.UUIDData.uuid
    for key,value in pairs{...} do
        if firstUuid ~= value.UUIDData.uuid then return false end
    end
    return true
end
