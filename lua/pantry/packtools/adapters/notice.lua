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

-- With a screen, a message longer than one line stops Neovim at a Press ENTER prompt; health keeps the whole text.
local show = function(line)
  local room = vim.v.echospace
  local screen = #vim.api.nvim_list_uis() > 0
  line = line:gsub("\n", " ")
  if screen and vim.fn.strdisplaywidth(line) > room then
    line = vim.fn.strcharpart(line, 0, room - 1) .. "…"
  end
  -- An error while the init file or an autocommand runs gets a header line naming it, so a screen hears of it
  -- once Neovim has entered and nothing is running.
  if vim.v.vim_did_enter == 0 and #vim.api.nvim_list_uis() > 0 then
    vim.api.nvim_create_autocmd("VimEnter", {
      once = true,
      callback = function()
        vim.schedule(function()
          vim.notify(line, vim.log.levels.ERROR)
        end)
      end,
    })
    return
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

  -- Without a screen the progress would only add lines to the output that scripts read.
  notice.progress = function(step)
    if #vim.api.nvim_list_uis() > 0 then
      vim.notify(line_of(step), vim.log.levels.INFO)
    end
  end

  return notice
end

return M
