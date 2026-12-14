local M = {}

local last_line_of = function(node)
  local _, _, row, column = node:range()
  return column == 0 and row or row + 1
end

M.find_function = function(root, kind_of, first_from, first_to, last_from, last_to)
  local found_first, found_last, ambiguous
  local function visit(node)
    local first, last = node:start() + 1, last_line_of(node)
    if ambiguous or first > last_to or last < last_from then
      return
    end
    if last <= last_to then
      local kind, opener = kind_of(node)
      local opening = opener and opener:start() + 1 or first
      if kind == "function" and opening >= first_from and opening <= first_to then
        if found_first and (opening ~= found_first or last ~= found_last) then
          ambiguous = true
          return
        end
        found_first, found_last = opening, last
      end
    end
    if first > first_to then
      return
    end
    for child in node:iter_children() do
      visit(child)
    end
  end
  visit(root)
  return not ambiguous and found_first or nil, found_last
end

M.all = function(root, kind_of)
  local found = {}
  local function visit(node)
    local kind, opener, alternative = kind_of(node, true)
    if kind then
      found[#found + 1] = { first = (opener or node):start() + 1, last = last_line_of(node) }
    end
    if alternative then
      found[#found + 1] = { first = alternative:start() + 1, last = last_line_of(node) }
    end
    for child in node:iter_children() do
      visit(child)
    end
  end
  visit(root)
  return found
end

local LISTS = { array = true, block_sequence = true, flow_sequence = true }
local PAIRS = { pair = true, block_mapping_pair = true, flow_pair = true }

local text_of = function(node, source)
  return (vim.treesitter.get_node_text(node, source):gsub("\n.*", ""))
end

local named_field = function(node, field)
  local value = node:field(field)[1]
  return value and value:named() and value or nil
end

local unbraced = function(text)
  return (text:match("^{?(.-)}?$"))
end

local title_of = function(node, source)
  local heading = node:named_child(0)
  local markdown = heading and named_field(heading, "heading_content")
  if markdown then
    local text = text_of(markdown, source)
    return heading:type() == "atx_heading" and text:gsub("%s+#+%s*$", "") or text
  end
  local latex = named_field(node, "text")
  if latex then
    return unbraced(text_of(latex, source))
  end
  if heading and heading:type() == "heading" then
    local text = text_of(heading, source)
    local label = heading:named_child(heading:named_child_count() - 1)
    if label and label:type() == "label" then
      text = text:sub(1, select(2, label:start()) - select(2, heading:start()))
    end
    return (text:gsub("^=+", ""))
  end
end

local name_of = function(node, kind, source)
  if kind == "section" then
    local title = title_of(node, source)
    return title and vim.trim(title)
  end
  local environment = named_field(node, "begin")
  if environment then
    local name = named_field(environment, "name")
    return name and unbraced(text_of(name, source))
  end
  local named = named_field(node, "name") or named_field(node, "key") or kind == "key" and node:named_child(0)
  return named and text_of(named, source) or nil
end

local index_of = function(node, parent)
  if not parent or not LISTS[parent:type()] or node:type() == "comment" then
    return nil
  end
  local index = 0
  for sibling in parent:iter_children() do
    if sibling:id() == node:id() then
      return index
    end
    if sibling:named() and sibling:type() ~= "comment" then
      index = index + 1
    end
  end
end

M.chain = function(node, kind_of, source, with_path, row, column)
  local chain, path = {}, with_path and {} or nil
  if node and row == nil then
    row, column = node:start()
  end
  while node do
    local kind, opener, alternative, named = kind_of(node, true)
    local parent = node:parent()
    local index = (kind or path) and index_of(node, parent)
    local name = kind and source and (named and text_of(named, source) or name_of(node, kind, source))
    if alternative then
      local first, start_column = alternative:start()
      if row > first or row == first and column >= start_column then
        table.insert(chain, 1, { line = first + 1, last = last_line_of(node), kind = "condition" })
      end
    end
    if kind then
      table.insert(chain, 1, {
        line = (opener or node):start() + 1,
        last = last_line_of(node),
        kind = kind,
        name = name,
        index = index,
      })
    end
    if path then
      if PAIRS[node:type()] then
        name = kind == "key" and name or name_of(node, "key", source)
        if name then
          table.insert(path, 1, { kind = "key", name = name })
        end
      end
      if index ~= nil then
        table.insert(path, 1, { index = index })
      end
    end
    node = parent
  end
  return chain, path
end

return M
