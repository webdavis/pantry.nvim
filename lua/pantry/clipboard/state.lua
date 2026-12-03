local or_miss = require("pantry.clipboard.or_miss")

local openers = { [")"] = "(", ["]"] = "[", ["}"] = "{" }

local count = function(text, char)
  return select(2, text:gsub(vim.pesc(char), ""))
end

-- A closing bracket that was not opened inside the URL belongs to the sentence around it.
local without_tail = function(url)
  while true do
    local last = url:sub(-1)
    local opener = openers[last]
    local dangling = opener and count(url, opener) < count(url, last)
    if not (dangling or last:match("[.,;:!?]")) then
      return url
    end
    url = url:sub(1, -2)
  end
end

local url_at = function(line, column)
  local from = 1
  while true do
    local first, last = line:find("%a[%w+.-]*://[^%s<>\"'`]+", from)
    if not first then
      return nil
    end
    local url = without_tail(line:sub(first, last))
    if column >= first and column < first + #url then
      return url, first
    end
    from = last + 1
  end
end

return {
  command = {
    desc = "Copy the last command",
    text = function()
      return or_miss(vim.fn.histget(":", -1), "no command yet")
    end,
  },
  search = {
    desc = "Copy the last search pattern",
    text = function()
      return or_miss(vim.fn.getreg("/"), "no search yet")
    end,
  },
  message = {
    desc = "Copy the last message",
    text = function()
      local messages = vim.split(vim.fn.execute("messages"), "\n", { trimempty = true })
      return or_miss(messages[#messages], "no message yet")
    end,
  },
  cwd = {
    desc = "Copy the working directory",
    text = function()
      return vim.fn.getcwd()
    end,
  },
  url = {
    desc = "Copy the URL under the cursor",
    text = function(ctx)
      local row, column = ctx.cursor[1], ctx.cursor[2] + 1
      local line = vim.api.nvim_buf_get_lines(ctx.buf, row - 1, row, false)[1]
      local url, first = url_at(line, column)
      if not url then
        return nil, "no URL under the cursor"
      end
      return url, nil, { from = { row, first - 1 }, to = { row, first + #url - 2 }, regtype = "v" }
    end,
  },
}
