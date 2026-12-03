local M = {}

local last_line_of = function(node)
  local _, _, row, column = node:range()
  return column == 0 and row or row + 1
end

M.all = function(root, kind_of)
  local found = {}
  local function visit(node)
    if kind_of(node) then
      found[#found + 1] = { first = node:start() + 1, last = last_line_of(node) }
    end
    for child in node:iter_children() do
      visit(child)
    end
  end
  visit(root)
  return found
end

local LISTS = { array = true, block_sequence = true, flow_sequence = true }

local text_of = function(node, source)
  return (vim.treesitter.get_node_text(node, source):gsub("\n.*", ""))
end

local name_of = function(node, kind, source)
  if kind == "section" then
    local heading = node:named_child(0)
    local title = heading and heading:field("heading_content")[1]
    if title then
      local text = text_of(title, source)
      if heading:type() == "atx_heading" then
        text = text:gsub("%s+#+%s*$", "")
      end
      return vim.trim(text)
    end
    return nil
  end
  local named = node:field("name")[1] or node:field("key")[1] or kind == "key" and node:named_child(0)
  return named and text_of(named, source) or nil
end

local index_of = function(node)
  local parent = node:parent()
  if not parent or not LISTS[parent:type()] then
    return nil
  end
  local index = 0
  for sibling in parent:iter_children() do
    if sibling:id() == node:id() then
      return index
    end
    if sibling:named() then
      index = index + 1
    end
  end
end

M.chain = function(node, kind_of, source)
  local chain = {}
  while node do
    local kind = kind_of(node)
    local line = node:start() + 1
    if kind then
      table.insert(chain, 1, {
        line = line,
        last = last_line_of(node),
        kind = kind,
        name = source and name_of(node, kind, source),
        index = index_of(node),
      })
    end
    node = node:parent()
  end
  return chain
end

return M
