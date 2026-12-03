local fit = require("pantry.foyer.fit")
local time = require("pantry.foyer.time")

local M = {}

local cells = vim.fn.strdisplaywidth

local git_line = function(header, width)
  local line = { { "  " }, { " " .. header.branch .. " ", "PantryFoyerBranch" } }
  if header.tracking then
    local counts = ("↑%d ↓%d"):format(header.tracking.ahead, header.tracking.behind)
    vim.list_extend(line, { { "  " }, { counts, "PantryFoyerTracking" } })
  end
  if header.commit then
    local room = width
    for _, segment in ipairs(line) do
      room = room - cells(segment[1])
    end
    local age = header.commit.age and (time.long(header.commit.age) .. " ") or ""
    local when = fit.right("   last commit " .. age .. "· ", room)
    vim.list_extend(line, { { when, "PantryFoyerCommit" }, { fit.right(header.commit.subject, room - cells(when)) } })
  end
  return line
end

M.lines = function(header, width)
  local room = width - cells("  " .. header.folder .. "   ")
  local lines = {
    { { "  " }, { header.folder, "PantryFoyerTitle" }, { "   " }, { fit.left(header.path, room), "PantryFoyerPath" } },
  }
  if header.branch then
    table.insert(lines, git_line(header, width))
  end
  return lines
end

return M
