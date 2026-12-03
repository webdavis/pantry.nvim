local M = {}

local EXPRESSIONS = {
  variable_declaration = true,
  assignment_statement = true,
  function_call = true,
  return_statement = true,
  binary_expression = true,
  field = true,
}

local at = function(root, row, column)
  return root:named_descendant_for_range(row, column, row, column)
end

M.new = function(deps)
  return function(source, lines)
    local root, columns
    return function(line, last)
      if not columns then
        columns = {}
        for text in (source .. "\n"):gmatch("([^\n]*)\n") do
          columns[#columns + 1] = #text:match("^%s*")
        end
        root = deps.root(source)
      end
      if not root or not columns[line] then
        return false
      end
      local row = line - 1
      local node = at(root, row, columns[line])
      local expression
      while node and node:start() == row do
        if EXPRESSIONS[node:type()] then
          expression = node
          break
        end
        node = node:parent()
      end
      if not expression then
        return false
      end
      local _, _, finish, column = expression:range()
      for other = line + 1, math.min(last, finish + (column > 0 and 1 or 0)) do
        if lines[other] == true then
          node = at(root, other - 1, columns[other])
          while node and node ~= expression do
            if node:type() == "block" or node:type() == "function_definition" then
              return false
            end
            node = node:parent()
          end
          return node == expression
        end
      end
      return false
    end
  end
end

return M
