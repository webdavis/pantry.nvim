local after_tab = function(cells, tab_widths)
  local stop = 0
  for _, width in ipairs(tab_widths) do
    stop = stop + width
    if stop > cells then
      return stop
    end
  end
  local last = tab_widths[#tab_widths]
  return cells + last - (cells - stop) % last
end

local display_width = function(text, tab_widths)
  local cells = 0
  for segment, tab in text:gmatch("([^\t]*)(\t?)") do
    cells = cells + vim.api.nvim_strwidth(segment)
    if tab ~= "" then
      cells = after_tab(cells, tab_widths)
    end
  end
  return cells
end

return function(text, limit, near, tab_widths)
  local width = display_width(text, tab_widths)
  if width > limit then
    return { over = width - limit }
  end
  if width >= limit - near then
    return { mark = limit }
  end
end
