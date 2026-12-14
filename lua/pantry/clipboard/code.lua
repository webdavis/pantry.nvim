local location = require("pantry.clipboard.location")
local treesitter = require("pantry.treesitter")
local selection = require("pantry.clipboard.selection")

local fenced = function(ctx)
  local text, detail = selection(ctx)
  if not text then
    return nil, detail
  end
  local width = 3
  for first, after in text:gmatch("()`+()") do
    width = math.max(width, after - first + 1)
  end
  local fence = ("`"):rep(width)
  local block = ("%s%s\n%s\n%s"):format(fence, vim.bo[ctx.buf].filetype, text, fence)
  local path, reason = location.path(ctx)
  if reason then
    return nil, reason
  end
  local header = path and ("%s:%s\n"):format(path, location.lines(ctx)) or ""
  return header .. block, nil, ctx.range
end

local is_definition = function(kind)
  local names_one = kind:find("function") or kind:find("method") or kind:find("class")
  return names_one and not kind:find("call")
end

local NAME_FIELDS = {
  field = "name",
  variable_declarator = "name",
  pair = "key",
  field_definition = "property",
  public_field_definition = "name",
  assignment_expression = "left",
}

local assigned_name = function(fn)
  local values = fn:parent()
  local field = values and NAME_FIELDS[values:type()]
  local name = field and values:field(field)[1]
  if name then
    return name:type() == "string" and name:named_child(0) or name
  end
  local assignment = values and values:type() == "expression_list" and values:parent()
  local names = assignment and assignment:named_child(0)
  if
    names
    and names:type() == "variable_list"
    and values:named_child_count() == 1
    and names:named_child_count() == 1
  then
    return names:named_child(0)
  end
end

local symbol = function(ctx)
  local node, has_parser = treesitter.node_at(ctx.buf, { ctx.cursor[1] - 1, ctx.cursor[2] })
  if not has_parser then
    return nil, "this buffer has no parser"
  end
  while node do
    local name = is_definition(node:type()) and (node:field("name")[1] or assigned_name(node))
    if name then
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
