local M = {}

M.text = function(node)
  return node and node.kind == "scalar" and node.text or nil
end

M.get = function(node, key)
  if node and node.kind == "map" then
    for _, pair in ipairs(node.pairs) do
      if pair.key.text == key then
        return pair.value, pair
      end
    end
  end
end

M.pairs = function(node)
  return node and node.kind == "map" and node.pairs or {}
end

M.items = function(node)
  return node and node.kind == "seq" and node.items or {}
end

M.scalars = function(node)
  if node and node.kind == "scalar" then
    return { node }
  end
  return vim.tbl_filter(function(item)
    return item.kind == "scalar"
  end, M.items(node))
end

M.is_true = function(node)
  local text = M.text(node)
  return text ~= nil and vim.tbl_contains({ "true", "True", "TRUE", "yes", "Yes", "on" }, text)
end

M.is_false = function(node)
  local text = M.text(node)
  return text ~= nil and vim.tbl_contains({ "false", "False", "FALSE", "no", "No", "off" }, text)
end

M.short = function(module)
  return (module:gsub("^ansible%.builtin%.", ""):gsub("^ansible%.legacy%.", ""))
end

M.templated = function(text)
  return text:find("{{", 1, true) ~= nil or text:find("{%", 1, true) ~= nil
end

M.free_form = function(text)
  local found = {}
  for key, value in text:gmatch("([%w_]+)=(%S+)") do
    found[key] = value:gsub("^[\"'](.*)[\"']$", "%1")
  end
  return found
end

return M
