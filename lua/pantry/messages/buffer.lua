local Presentation = require("pantry.messages.core.presentation")

local M = {}

M.new = function(deps)
  local write = function(buf, lines)
    deps.bo[buf].modifiable = true
    deps.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    deps.bo[buf].modifiable = false
  end

  return function(entries)
    local lines = {}
    for _, entry in ipairs(entries) do
      local time = entry.added and deps.date("%H:%M:%S", entry.added)
      for _, line in ipairs(Presentation.lines(entry, time)) do
        lines[#lines + 1] = line
      end
    end
    for _, win in ipairs(deps.api.nvim_tabpage_list_wins(0)) do
      local open = deps.api.nvim_win_get_buf(win)
      if deps.bo[open].filetype == "pantry-messages" then
        write(open, lines)
        deps.api.nvim_set_current_win(win)
        deps.api.nvim_win_set_cursor(win, { 1, 0 })
        return
      end
    end
    local before = deps.api.nvim_get_current_buf()
    local buf = deps.api.nvim_create_buf(false, true)
    write(buf, lines)
    deps.bo[buf].bufhidden = "wipe"
    local opened, win = pcall(deps.api.nvim_open_win, buf, true, { split = "below", win = -1 })
    if not opened then
      deps.api.nvim_buf_delete(buf, { force = true })
      if not win:find("E36:", 1, true) then
        error(win, 0)
      end
      deps.notify("No room for the message history", vim.log.levels.WARN)
      return
    end
    deps.api.nvim_set_option_value("wrap", true, { scope = "local", win = win })
    deps.keymap.set("n", "q", function()
      if not pcall(deps.api.nvim_win_close, 0, false) then
        deps.api.nvim_win_set_buf(
          0,
          deps.api.nvim_buf_is_valid(before) and before or deps.api.nvim_create_buf(true, false)
        )
      end
    end, { buffer = buf, desc = "messages: Close the history" })
    deps.bo[buf].filetype = "pantry-messages"
  end
end

return M
