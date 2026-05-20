-- returns true if the x.record0 is the same as y.record0
-- can be used in a Deduplicate ESP engine to deduplicate based only on the first element of each pair
function pred(x, y)
  return x.UUIDData.uuid == y.UUIDData.uuid
end