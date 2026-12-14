local M = {}

local line_of = function(problem)
  local parts = { "packtools:" }
  if problem.plugin then
    parts[#parts + 1] = problem.plugin .. ":"
  end
  parts[#parts + 1] = problem.field
  parts[#parts + 1] = problem.message
  return table.concat(parts, " ")
end

-- A message longer than one line stops Neovim at a Press ENTER prompt; health keeps the whole text.
local show = function(line)
  local room = vim.v.echospace
  line = line:gsub("\n", " ")
  if vim.fn.strdisplaywidth(line) > room then
    line = vim.fn.strcharpart(line, 0, room - 1) .. "…"
  end
  vim.notify(line, vim.log.levels.ERROR)
end

M.new = function()
  local notice = {}
  local shown = {}

  notice.problems = function(problems)
    local lines, places = {}, {}
    for _, problem in ipairs(problems) do
      local line = line_of(problem)
      if not shown[line] then
        shown[line] = true
        lines[#lines + 1] = line
        places[#places + 1] = tostring(problem.plugin or "list")
      end
    end
    if #lines == 1 then
      show(lines[1])
    elseif #lines > 1 then
      show(("packtools: %d problems (%s); see actions().health()"):format(#lines, table.concat(places, ", ")))
    end
  end

  notice.problem = function(problem)
    notice.problems({ problem })
  end

  return notice
end

return M
