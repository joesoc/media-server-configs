-- return true if a number plate is in a watchlist. Used to filter out plates that are not listed.

-- The list below is just for illustration, and should be replaced the list of actual plates of interest.

-- (Note the values associated with the number plates in the lua table below, e.g. 'true', are not used by this analysis. Any non-nil value will have the same effect.)

plate_watchlist = {
	["BMT216A"] = true,
	["248RPA"] = true,
	["KAR120C"] = true
}

function pred(record)
	return plate_watchlist[record.NumberPlateData.plateread] ~= nil
end
