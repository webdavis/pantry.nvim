local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")

local M = {}

local WIDE = 60

M.NO_SOURCE = "ansible: no source line for fact gathering"

local labelled = function(row, wide)
  local line = row.text
  for _, label in ipairs(row.labels or {}) do
    line = line .. "  (" .. label .. ")"
  end
  if row.kind == "automatic" and not wide then
    line = line .. "  (automatic)"
  end
  return line
end

local location = function(row)
  if row.kind == "automatic" then
    return "automatic"
  elseif row.path and row.row then
    return ("%s:%d"):format(vim.fs.basename(row.path), row.row + 1)
  end
  return ""
end

-- Plays as headings with their tasks indented under them, each task's place on the right when there is room.
M.view = function(name, rows, width)
  local wide = width >= WIDE
  local view = { title = (" Outline · %s "):format(name), body = {}, rows = {} }
  for index, row in ipairs(rows) do
    local line
    if row.kind == "play" then
      if index > 1 then
        view.body[#view.body + 1] = ""
      end
      line = text.clip_chunks({ { " " .. row.text, style.HEADING } }, width)
    else
      local left = { { "   " .. labelled(row, wide), row.kind == "automatic" and style.DIM or nil } }
      line = wide and text.row(left, { { location(row) .. " ", style.DIM } }, width) or text.clip_chunks(left, width)
    end
    view.body[#view.body + 1] = line
    view.rows[#view.body] = row
  end
  if #rows == 0 then
    view.body[1] = { { " No tasks.", style.DIM } }
  end
  local keys = wide and { { "j/k", "select" }, { "/", "find" }, { "Enter", "source" }, { "q", "close" } }
    or { { "j/k", "move" }, { "/", "find" }, { "Enter", "source" }, { "q", "close" } }
  view.legend = style.legend(keys, "FloatFooter")
  return view
end

return M
