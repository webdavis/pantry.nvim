local arguments = require("pantry.sticky-context.read.arguments")
local data = require("pantry.sticky-context.read.data")
local declaration = require("pantry.sticky-context.read.declaration")
local problems = require("pantry.sticky-context.read.problems")
local return_type = require("pantry.sticky-context.read.return_type")
local section = require("pantry.sticky-context.read.section")
local shape = require("pantry.sticky-context.read.shape")
local test_block = require("pantry.sticky-context.read.test_block")

local M = {}

local function_node = function(node, kind_of, row)
  local found
  while node and node:start() >= row do
    if node:start() == row and kind_of(node) == "function" then
      found = node
    end
    node = node:parent()
  end
  return found
end

M.new = function(deps)
  return function(buf, subject, cursor, path, history, file)
    local root, kind_of, language = deps.tree(buf)
    if not root then
      return history or {}
    end
    local row = cursor[1] - 1
    local at = root:named_descendant_for_range(row, cursor[2], row, cursor[2])
    local text_of = function(child)
      return deps.text_of(child, buf)
    end
    local test = type(file) == "string" and test_block.at(at, language, file, text_of) or nil
    if test then
      test.file, test.language = file, language
    end
    if subject.kind == "function" then
      local node = function_node(at, kind_of, subject.line - 1)
      local values, columns = {}
      if node then
        values = shape.of(node, kind_of, text_of)
        values.lines = subject.last - subject.line + 1
        values.doc = declaration.doc_of(node, text_of)
        values.return_type = return_type.of(node, language, text_of)
        if language == "bash" then
          values.arguments = arguments.of(node, text_of)
        elseif language == "go" then
          local _, start, _, finish = node:range()
          columns = { start = start + 1, finish = finish + 1 }
        end
      end
      values.problems = problems.count(deps.diagnostics(buf), subject)
      if history then
        for name, value in pairs(history) do
          values[name] = value
        end
      end
      values.test_block = test
      return values, columns, node, root, kind_of, language
    end
    if language == "markdown" then
      local enclosing = at
      while enclosing and kind_of(enclosing) ~= "section" do
        enclosing = enclosing:parent()
      end
      if enclosing then
        return section.of(enclosing, deps.text_of(enclosing, buf))
      end
    end
    local values = data.of(at)
    values.path = path and #path > 0 and path or nil
    values.test_block = test
    return values
  end
end

return M
