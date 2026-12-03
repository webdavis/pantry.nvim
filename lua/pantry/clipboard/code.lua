local location = require("pantry.clipboard.location")

local fenced = function(ctx)
  if not ctx.selection then
    return nil, "no text is selected"
  end
  local block = ("```%s\n%s\n```"):format(vim.bo[ctx.buf].filetype, ctx.selection)
  local path = location.path(ctx)
  local header = path and ("%s:%s\n"):format(path, location.lines(ctx)) or ""
  return header .. block, nil, ctx.range
end

local is_definition = function(kind)
  local names_one = kind:find("function") or kind:find("method") or kind:find("class")
  return names_one and not kind:find("call")
end

local symbol = function(ctx)
  local parser = vim.treesitter.get_parser(ctx.buf, nil, { error = false })
  if not parser then
    return nil, "this buffer has no parser"
  end
  parser:parse()
  local node = vim.treesitter.get_node({ bufnr = ctx.buf, pos = { ctx.cursor[1] - 1, ctx.cursor[2] } })
  while node do
    local name = node:field("name")[1]
    if name and is_definition(node:type()) then
      local first_row, first_col, last_row, end_col = name:range()
      local range = { from = { first_row + 1, first_col }, to = { last_row + 1, end_col - 1 }, regtype = "v" }
      return vim.treesitter.get_node_text(name, ctx.buf), nil, range
    end
    node = node:parent()
  end
  return nil, "no function or class here"
end

return {
  code_block = {
    desc = "Copy the selection as a fenced code block",
    mode = "x",
    text = fenced,
  },
  symbol = {
    desc = "Copy the name of the function or class around the cursor",
    text = symbol,
  },
}
