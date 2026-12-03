local treesitter = require("pantry.treesitter")

local M = {}

M.spans = function(captures, place, floor, length)
  local row, spans = place.match.row, {}
  for _, capture in ipairs(captures) do
    local from = math.max((capture[1] == row and capture[2] or 0) + place.shift, floor)
    local to = (capture[3] == row and capture[4] or length) + place.shift
    if to > from then
      table.insert(spans, { from, to, capture[5] })
    end
  end
  return spans
end

M.captures = function(buf, row)
  if not vim.treesitter.highlighter.active[buf] then
    return {}
  end
  local root, lang = treesitter.root(buf)
  local query = root and vim.treesitter.query.get(lang, "highlights")
  local found = {}
  if query then
    for id, node in query:iter_captures(root, buf, row, row + 1) do
      local first, first_col, last, last_col = node:range()
      table.insert(found, { first, first_col, last, last_col, "@" .. query.captures[id] .. "." .. lang })
    end
  end
  return found
end

local ns = vim.api.nvim_create_namespace("pantry.search.list.syntax")

-- shortcut: only the first rows are coloured, so a huge list opens at once. Colour rows as they scroll into view if
-- the plain rows below are missed.
local limit = 500

local paint_row = function(buf, line, place, laid)
  local captures = M.captures(place.buf, place.match.row)
  for _, span in ipairs(M.spans(captures, place, laid.text_col, #laid.lines[line] - place.shift)) do
    vim.api.nvim_buf_set_extmark(buf, ns, line - 1, span[1], { end_col = span[2], hl_group = span[3], priority = 100 })
  end
end

M.paint = function(buf, laid)
  for line = 1, math.min(#laid.lines, limit) do
    if laid.places[line] then
      paint_row(buf, line, laid.places[line], laid)
    end
  end
end

return M
