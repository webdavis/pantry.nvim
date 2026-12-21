local api = vim.api
local peek = require("pantry.helptools.core.peek")

local close = function(win)
  if win and api.nvim_win_is_valid(win) then
    api.nvim_win_close(win, true)
  end
end

local open = function(page, tag)
  local found = vim.fn.taglist("^" .. vim.fn.escape(tag, "\\.*[]~^$") .. "$")[1]
  local lines = found and peek.excerpt(vim.fn.readfile(found.filename), tag, 12) or {}
  if #lines == 0 then
    return
  end
  local buf = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].filetype, vim.bo[buf].modifiable = "help", false
  local win = api.nvim_open_win(buf, false, {
    relative = "cursor",
    row = 1,
    col = 0,
    width = math.min(80, vim.o.columns - 4),
    height = #lines,
    border = "rounded",
    title = " " .. tag .. " ",
    footer = " enter open   q close ",
    footer_pos = "center",
  })
  vim.wo[win].conceallevel = 2
  local follow = function()
    close(win)
    api.nvim_set_current_win(page)
    vim.cmd.help(tag)
  end
  vim.keymap.set("n", "<CR>", follow, { buffer = buf, nowait = true })
  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, function()
      close(win)
    end, { buffer = buf, nowait = true })
  end
  local at = api.nvim_win_get_cursor(page)
  api.nvim_create_autocmd("CursorMoved", {
    buffer = api.nvim_win_get_buf(page),
    callback = function()
      if not api.nvim_win_is_valid(win) then
        return true
      end
      if not vim.deep_equal(at, api.nvim_win_get_cursor(page)) then
        close(win)
        return true
      end
    end,
  })
  return win
end

-- Maps K on the page so it peeks at a |link|; anywhere else K stays the page's own.
-- Returns the function that puts the page's own K back.
return function(buf)
  local win
  local own = vim.api.nvim_buf_call(buf, function()
    return vim.fn.maparg("K", "n", false, true)
  end)
  own = own.lhs and own or nil
  vim.keymap.set("n", "K", function()
    local cursor = api.nvim_win_get_cursor(0)
    local tag = peek.link_at(api.nvim_get_current_line(), cursor[2])
    if not tag and own and own.callback then
      return own.callback()
    elseif not tag and own then
      return api.nvim_feedkeys(vim.keycode(own.rhs), own.noremap == 1 and "n" or "m", false)
    elseif not tag then
      return vim.cmd("normal! " .. vim.v.count1 .. "K")
    end
    if win and api.nvim_win_is_valid(win) then
      return api.nvim_set_current_win(win)
    end
    win = open(api.nvim_get_current_win(), tag)
  end, { buffer = buf, desc = "Peek at the link under the cursor" })
  return function()
    if not api.nvim_buf_is_valid(buf) then
      return
    end
    pcall(vim.keymap.del, "n", "K", { buffer = buf })
    if own and own.buffer == 1 then
      api.nvim_buf_call(buf, function()
        vim.fn.mapset(own)
      end)
    end
  end
end
