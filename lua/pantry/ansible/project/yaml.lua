local M = {}

M.available = function()
  return vim.treesitter.language.add("yaml") == true
end

local SCALARS = {
  plain_scalar = true,
  double_quote_scalar = true,
  single_quote_scalar = true,
  block_scalar = true,
  alias = true,
}

local decode = function(kind, text)
  if kind == "double_quote_scalar" then
    text = text:sub(2, -2):gsub("\\(.)", { n = "\n", t = "\t", ['"'] = '"', ["\\"] = "\\" })
  elseif kind == "single_quote_scalar" then
    text = text:sub(2, -2):gsub("''", "'")
  elseif kind == "block_scalar" then
    local indicator, body = text:match("^([^\n]*)\n?(.*)$")
    local lines = vim.split(body, "\n")
    local indent = math.huge
    for _, line in ipairs(lines) do
      if line:find("%S") then
        indent = math.min(indent, #line:match("^%s*"))
      end
    end
    lines = vim.tbl_map(function(line)
      return line:sub(indent + 1)
    end, lines)
    return table.concat(lines, indicator:find(">", 1, true) and " " or "\n")
  end
  return (text:gsub("%s*\n%s*", " "))
end

local raw = function(lines, row, col, end_row, end_col)
  local pieces = {}
  for at = row, end_row do
    local line = lines[at + 1] or ""
    local from = at == row and col or #line:match("^%s*")
    local to = at == end_row and end_col or #line
    pieces[#pieces + 1] = { row = at, col = from, text = line:sub(from + 1, to) }
  end
  return pieces
end

local convert

local scalar = function(node, source, lines)
  local row, col, end_row, end_col = node:range()
  local text = vim.treesitter.get_node_text(node, source)
  return {
    kind = "scalar",
    text = decode(node:type(), text),
    row = row,
    col = col,
    end_row = end_row,
    end_col = end_col,
    raw = raw(lines, row, col, end_row, end_col),
  }
end

local container = function(node, kind)
  local row, col, end_row, end_col = node:range()
  return { kind = kind, row = row, col = col, end_row = end_row, end_col = end_col, pairs = {}, items = {} }
end

local key_node = function(pair, source, lines)
  local key = pair:field("key")[1]
  local converted = key and convert(key, source, lines)
  if converted and converted.kind == "scalar" then
    return converted
  end
  local row, col = pair:range()
  return { kind = "scalar", text = "", row = row, col = col, end_row = row, end_col = col }
end

convert = function(node, source, lines)
  local kind = node:type()
  if kind == "block_node" or kind == "flow_node" then
    local tag, inner
    for child in node:iter_children() do
      if child:named() then
        local child_kind = child:type()
        if child_kind == "tag" then
          tag = vim.treesitter.get_node_text(child, source)
        elseif child_kind ~= "anchor" and child_kind ~= "comment" then
          inner = child
        end
      end
    end
    local converted = inner and convert(inner, source, lines) or scalar(node, source, lines)
    converted.tag = tag
    return converted
  elseif SCALARS[kind] then
    return scalar(node, source, lines)
  elseif kind == "block_mapping" or kind == "flow_mapping" then
    local map = container(node, "map")
    for child in node:iter_children() do
      local child_kind = child:type()
      if child_kind == "block_mapping_pair" or child_kind == "flow_pair" then
        local value = child:field("value")[1]
        map.pairs[#map.pairs + 1] = {
          key = key_node(child, source, lines),
          value = value and convert(value, source, lines) or nil,
        }
      end
    end
    return map
  elseif kind == "block_sequence" or kind == "flow_sequence" then
    local seq = container(node, "seq")
    for child in node:iter_children() do
      local item = child:type() == "block_sequence_item" and child:named_child(0) or child
      if item and item:named() and item:type() ~= "comment" then
        seq.items[#seq.items + 1] = convert(item, source, lines)
      end
    end
    return seq
  end
  return scalar(node, source, lines)
end

M.read = function(text)
  local parser = vim.treesitter.get_string_parser(text, "yaml")
  local root = parser:parse()[1]:root()
  local lines = vim.split(text, "\n")
  for document in root:iter_children() do
    if document:type() == "document" then
      for child in document:iter_children() do
        if child:named() and child:type() ~= "comment" then
          return convert(child, text, lines)
        end
      end
    end
  end
end

return M
