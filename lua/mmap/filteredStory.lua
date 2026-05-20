-- returns true if the result is not a 'Short story'
function pred(x)
  return x.NewsSegmentationResult.type ~= "Short story"
end