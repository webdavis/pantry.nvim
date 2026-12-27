local M = {}

-- Gives the 'vartabstop' that puts the tabs of a header where the window behind it puts them.
-- `widths` are the window's own tab widths. The last one repeats.
M.behind = function(widths, gutter, leftcol)
  local index = 1
  local stop = widths[1]
  while stop <= leftcol do
    index = math.min(index + 1, #widths)
    stop = stop + widths[index]
  end
  local stops = { gutter + stop - leftcol }
  for later = math.min(index + 1, #widths), #widths do
    stops[#stops + 1] = widths[later]
  end
  return table.concat(stops, ",")
end

return M
