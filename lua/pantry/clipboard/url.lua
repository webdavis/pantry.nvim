local openers = { [")"] = "(", ["]"] = "[", ["}"] = "{" }

local count = function(text, char)
  return select(2, text:gsub(vim.pesc(char), ""))
end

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
    local first, last = line:find([[%a[%w+.-]*://[^%s<>"'`]+]], from)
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
  url = {
    desc = "Copy the URL under the cursor",
    text = function(ctx)
      local row, column = ctx.cursor[1], ctx.cursor[2] + 1
      local url, first = url_at(ctx.read_line(ctx.buf, row), column)
      if not url then
        return nil, "no URL under the cursor"
      end
      return url, nil, { from = { row, first - 1 }, to = { row, first + #url - 2 }, regtype = "v" }
    end,
  },
}
