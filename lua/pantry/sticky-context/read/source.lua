local arguments = require("pantry.sticky-context.read.arguments")
local data = require("pantry.sticky-context.read.data")
local declaration = require("pantry.sticky-context.read.declaration")
local problems = require("pantry.sticky-context.read.problems")
local return_type = require("pantry.sticky-context.read.return_type")
local section = require("pantry.sticky-context.read.section")
local shape = require("pantry.sticky-context.read.shape")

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
  return function(buf, subject, cursor, path, win)
    local scope = subject.kind == "function" and subject or nil
    local history = deps.history and deps.history(win, buf, scope, cursor)
    local root, kind_of, language = deps.tree(buf)
    if not root then
      return history or {}
    end
    local row = cursor[1] - 1
    local at = root:named_descendant_for_range(row, cursor[2], row, cursor[2])
    if scope then
      local node = function_node(at, kind_of, subject.line - 1)
      local values = {}
      if node then
        local text_of = function(child)
          return deps.text_of(child, buf)
        end
        values = shape.of(node, kind_of, text_of)
        values.lines = subject.last - subject.line + 1
        values.doc = declaration.doc_of(node, text_of)
        values.return_type = return_type.of(node, language, text_of)
        if language == "bash" then
          values.arguments = arguments.of(node, text_of)
        end
      end
      values.problems = problems.count(deps.diagnostics(buf), subject)
      if history then
        for name, value in pairs(history) do
          values[name] = value
        end
      end
      return values
    end
    local enclosing = at
    while enclosing and kind_of(enclosing) ~= "section" do
      enclosing = enclosing:parent()
    end
    if enclosing then
      return section.of(enclosing, deps.text_of(enclosing, buf))
    end
    local values = data.of(at)
    values.path = path and #path > 0 and path or nil
    return values
  end
end

return M
