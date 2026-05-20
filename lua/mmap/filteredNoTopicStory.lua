-- returns true if the result is not a 'No topic'
function pred(x)
  return x.NewsSegmentationResult.type ~= "No topic"
end