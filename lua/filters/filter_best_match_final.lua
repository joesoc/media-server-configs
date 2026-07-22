-- filter_best_match_final.lua
-- Post-OCR best-match filter for Kapish CDDRI pipeline.
--
-- CombineResultsWithSources (Type=or) feeds records with:
--   rec.OrOperationData.originaltrackname = source track name
--   Input0 = ObjRecCombineSrc.Output  (Default_Image + ObjectRecognition.Result)
--   Input1+ = OCR result tracks
--
-- ObjRecCombineSrc produces one record per ObjectRecognition match, each with:
--   rec.CombineOperationData.combinedRecords[1].ObjectRecognitionResult
--   (same path used by filter_not_id_card.lua — proven working)
--
-- Strategy:
--   1. On every ObjRecCombineSrc record, update the global winner (highest conf).
--   2. Drop ObjRec records from the Response output.
--   3. Keep only OCR records whose category matches the winner.
--   4. If no winner is ever found, pass OCR through (fail-open).

local winnerType = nil
local winnerConf = 0
local sawObjRec = false
local dumpedKeys = false

local function considerIdentity(ident, conf)
    if not ident or ident == "" then return end
    conf = tonumber(conf) or 0
    if conf > winnerConf then
        winnerConf = conf
        winnerType = ident
        log("filter_best_final: candidate winner=" .. ident .. " @ " .. conf)
    end
end

local function considerObj(obj)
    if not obj or type(obj) ~= "table" then return end
    -- Single result object
    if obj.identity then
        considerIdentity(obj.identity.identifier, obj.identity.confidence)
        return
    end
    -- Array-like of results (rare for ObjRec but safe)
    for i = 1, 5 do
        local item = obj[i]
        if item and type(item) == "table" and item.identity then
            considerIdentity(item.identity.identifier, item.identity.confidence)
        end
    end
end

local function scanCombinedRecords(cod)
    if not cod or type(cod) ~= "table" then return end

    -- Lua form used by filter_not_id_card.lua
    local cr = cod.combinedRecords
    if cr then
        local n = 0
        -- MediaServer arrays may be 0- or 1-indexed; probe both
        for i = 0, 9 do
            local r = cr[i]
            if r and type(r) == "table" then
                n = n + 1
                considerObj(r.ObjectRecognitionResult)
                considerObj(r.ObjectRecognitionResultAndImage)
            end
        end
        -- Some builds expose combinedRecords as a list of .record children
        if cr.record then
            local recs = cr.record
            if type(recs) == "table" then
                if recs.ObjectRecognitionResult or recs.ObjectRecognitionResultAndImage then
                    considerObj(recs.ObjectRecognitionResult)
                    considerObj(recs.ObjectRecognitionResultAndImage)
                else
                    for i = 1, 9 do
                        local r = recs[i]
                        if r and type(r) == "table" then
                            n = n + 1
                            considerObj(r.ObjectRecognitionResult)
                            considerObj(r.ObjectRecognitionResultAndImage)
                        end
                    end
                end
            end
        end
        log("filter_best_final: scanned combinedRecords entries≈" .. tostring(n))
    end

    -- XML-style record0 / record1 keys (also appear in some Lua paths)
    for i = 0, 9 do
        local r = cod["record" .. tostring(i)]
        if r and type(r) == "table" then
            considerObj(r.ObjectRecognitionResult)
            considerObj(r.ObjectRecognitionResultAndImage)
        end
    end
end

local function dumpTopKeys(rec, label)
    if dumpedKeys then return end
    dumpedKeys = true
    local keys = {}
    if type(rec) == "table" then
        for k, v in pairs(rec) do
            -- Never log values (may contain image binary)
            keys[#keys + 1] = tostring(k) .. ":" .. type(v)
        end
    end
    table.sort(keys)
    log("filter_best_final: " .. label .. " keys=[" .. table.concat(keys, ", ") .. "]")

    if rec.CombineOperationData and type(rec.CombineOperationData) == "table" then
        local ck = {}
        for k, v in pairs(rec.CombineOperationData) do
            ck[#ck + 1] = tostring(k) .. ":" .. type(v)
        end
        table.sort(ck)
        log("filter_best_final: CombineOperationData keys=[" .. table.concat(ck, ", ") .. "]")
    end

    if rec.OrOperationData and type(rec.OrOperationData) == "table" then
        local ok = {}
        for k, v in pairs(rec.OrOperationData) do
            ok[#ok + 1] = tostring(k) .. ":" .. type(v)
        end
        table.sort(ok)
        log("filter_best_final: OrOperationData keys=[" .. table.concat(ok, ", ") .. "]")
    end
end

function determineWinner(rec)
    -- Direct fields (unlikely after Or wrap, but cheap)
    considerObj(rec.ObjectRecognitionResult)
    considerObj(rec.ObjectRecognitionResultAndImage)

    -- Primary path: CombineOperationData at top level (preserved through Or)
    scanCombinedRecords(rec.CombineOperationData)

    -- Nested under OrOperationData (if Or wraps payload)
    if rec.OrOperationData then
        considerObj(rec.OrOperationData.ObjectRecognitionResult)
        considerObj(rec.OrOperationData.ObjectRecognitionResultAndImage)
        scanCombinedRecords(rec.OrOperationData.CombineOperationData)
    end

    sawObjRec = true
end

function getTrack(rec)
    if rec.OrOperationData and rec.OrOperationData.originaltrackname then
        return tostring(rec.OrOperationData.originaltrackname)
    end
    if rec.trackname then
        return tostring(rec.trackname)
    end
    return ""
end

function getCategory(track)
    if track == "" then return nil end
    if track:match("ObjRec") then return "OBJREC" end
    if track:match("^Passport") then return "AU_PPT" end
    if track:match("^MedicareCard") then return "AU_MC" end
    if track:match("^DriversLicense") then return "DL" end
    if track:match("^UnidentifiedDocument") then return "UNIDENTIFIED" end
    return nil
end

function winnerIsDL()
    return winnerType and winnerType:match("_DL$") ~= nil
end

function pred(rec)
    local track = getTrack(rec)

    -- Collect winner from ALL ObjRecCombineSrc records (one per OR match).
    -- OR finishes before OCR, so these arrive first.
    if track:match("ObjRecCombineSrc") then
        dumpTopKeys(rec, "ObjRecCombineSrc")
        determineWinner(rec)
        if winnerType then
            log("filter_best_final: after ObjRec track, current winner="
                .. winnerType .. " @ " .. winnerConf)
        else
            log("filter_best_final: after ObjRec track, winner still nil")
        end
        return false  -- never emit ObjRec into Response
    end

    local category = getCategory(track)

    -- Unknown / unidentified: pass through
    if not category or category == "UNIDENTIFIED" then
        log("filter_best_final: PASS track=" .. track .. " (unclassified/unidentified)")
        return true
    end

    -- Fail-open: if we never found a winner, keep all OCR
    if not winnerType then
        log("filter_best_final: PASS track=" .. track
            .. " (no winner yet, fail-open)")
        return true
    end

    local pass = false
    if winnerIsDL() and category == "DL" then
        pass = true
    elseif winnerType == "AU_PPT" and category == "AU_PPT" then
        pass = true
    elseif winnerType == "AU_MC" and category == "AU_MC" then
        pass = true
    end

    if pass then
        log("filter_best_final: PASS track=" .. track
            .. " category=" .. category .. " winner=" .. winnerType)
    else
        log("filter_best_final: DROP track=" .. track
            .. " category=" .. category .. " winner=" .. winnerType)
    end
    return pass
end
