local builtin = dofile("lua/pantry/yamlect/builtin_types.lua")
local leaf_class = "pantry.yamlect.Type"
local tree = {}

for name in pairs(builtin) do
  local node = tree
  local fields = vim.split(name, ".", { plain = true })
  for i = 1, #fields - 1 do
    local field = fields[i]
    node[field] = node[field] or {}
    node = node[field]
  end
  node[fields[#fields]] = leaf_class
end

local class_for = function(class, field)
  return class .. "." .. field:gsub("_", "_u"):gsub("%-", "_h")
end

local function emit_class(class, node)
  io.write("\n---@class ", class, "\n")
  local fields = vim.tbl_keys(node)
  table.sort(fields)
  for _, field in ipairs(fields) do
    local field_name = field:match("^[A-Za-z_][A-Za-z0-9_]*$") and field or ("[%q]"):format(field)
    local field_class = type(node[field]) == "table" and class_for(class, field) or leaf_class
    io.write("---@field ", field_name, " ", field_class, "\n")
  end
  for _, field in ipairs(fields) do
    if type(node[field]) == "table" then
      emit_class(class_for(class, field), node[field])
    end
  end
end

io.write("---@meta\n\n-- Regenerate with just yamlect-types.\n\n---@class ", leaf_class, "\n")
emit_class("pantry.yamlect.Types", tree)
