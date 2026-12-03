local M = {}

local LISTS = { array = true, block_sequence = true, flow_sequence = true }

local named_children = function(node)
  local children = {}
  for child in node:iter_children() do
    if child:named() and not child:type():find("comment") then
      children[#children + 1] = child
    end
  end
  return children
end

local item_of = function(node)
  while node and node:parent() do
    local list = node:parent()
    if LISTS[list:type()] then
      local items = named_children(list)
      for index, item in ipairs(items) do
        if item:id() == node:id() then
          return { index = index, count = #items }
        end
      end
    end
    node = list
  end
end

M.of = function(node)
  return { item = item_of(node) }
end

return M
