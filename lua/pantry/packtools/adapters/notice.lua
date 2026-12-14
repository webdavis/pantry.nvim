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

M.new = function()
  local notice = {}
  local shown = {}

  -- More than one line would stop Neovim at a Press ENTER prompt, so several problems become one line.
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
      vim.notify(lines[1], vim.log.levels.ERROR)
    elseif #lines > 1 then
      local summary = "packtools: %d problems (%s); see actions().health()"
      vim.notify(summary:format(#lines, table.concat(places, ", ")), vim.log.levels.ERROR)
    end
  end

  notice.problem = function(problem)
    notice.problems({ problem })
  end

  return notice
end

return M
