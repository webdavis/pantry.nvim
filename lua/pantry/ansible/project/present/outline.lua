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

M.view = function(name, rows, width)
  local wide = width >= WIDE
  local pad = wide and "  " or " "
  local view = { title = pad .. "Outline   " .. name, body = {}, rows = {} }
  for index, row in ipairs(rows) do
    if row.kind == "play" and index > 1 then
      view.body[#view.body + 1] = ""
    end
    local left = pad .. labelled(row, wide)
    local line = wide and row.kind ~= "play" and text.spread(left, location(row) .. "  ", width)
      or text.clip(left, width)
    view.body[#view.body + 1] = line
    view.rows[#view.body] = row
  end
  if #rows == 0 then
    view.body[1] = pad .. "No tasks."
  end
  view.legend = wide and "  j/k select   / find   Enter source   q close" or " j/k move  / find  Enter source  q close"
  return view
end

return M
