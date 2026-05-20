-- Look for a SpeechToTextResult with matched set true
function pred(record)
    local foundMatch =  false

    -- recursively check all subrecords of a Combine record
    if (record.CombineOperationData) then
        foundMatch = pred(record.CombineOperationData.record0)
        local i = 1
        while (not foundMatch and record.CombineOperationData.combinedRecords[i]) do
            foundMatch = pred(record.CombineOperationData.combinedRecords[i])
            i = i + 1
        end
    -- recursively check all subrecords of an And record
    elseif (record.AndOperationData) then
        local i = 0
        while (not foundMatch and record.AndOperationData["record" .. i]) do
            foundMatch = pred(record.AndOperationData["record" .. i])
            i = i + 1
        end
    -- if record is a normal single record, check for a SpeechToTextResult with matched set
    else
        foundMatch = record.SpeechToTextResult and record.SpeechToTextResult.matched
    end

    return foundMatch
end