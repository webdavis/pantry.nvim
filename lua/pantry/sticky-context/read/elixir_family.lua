local calls = require("pantry.sticky-context.read.calls")

local M = {}

local function target(node, text_of)
  local name = node and node:type() == "call" and node:field("target")[1]
  return name and text_of(name)
end

local function argument(node)
  local args = node and node:named_child(1)
  return args and args:named_child(0)
end

local function attribute(node, text_of)
  local operand = node and node:type() == "unary_operator" and node:field("operand")[1]
  return target(operand, text_of), operand and argument(operand)
end

M.declared = function(fn, text_of)
  local body = fn:parent()
  local owner = body and body:parent()
  local kind = target(owner, text_of)
  if kind == "defimpl" then
    local name = argument(owner)
    return name and text_of(name)
  end
  if kind ~= "defmodule" or fn:type() ~= "call" then
    return nil
  end
  local name = calls.declaration(fn)
  local previous = fn:prev_named_sibling()
  while previous do
    local attr, value = attribute(previous, text_of)
    if attr == "impl" and value then
      if value:type() == "alias" then
        return text_of(value)
      end
      if text_of(value) ~= "true" then
        return nil
      end
      local found
      for child in body:iter_children() do
        local behaviour, module = attribute(child, text_of)
        if target(child, text_of) == "use" then
          return nil
        end
        if behaviour == "behaviour" and module then
          if found then
            return nil
          end
          found = text_of(module)
        end
      end
      return found
    end
    local same = target(previous, text_of) == target(fn, text_of) and calls.declaration(previous)
    if not attr and previous:type() ~= "comment" and not (same and name and text_of(same) == text_of(name)) then
      return nil
    end
    previous = previous:prev_named_sibling()
  end
end

M.from_hover = function(reply)
  local contents = type(reply) == "table" and reply.contents
  local text = type(contents) == "table" and contents.value or contents
  if type(text) == "string" then
    return text:match("Implementing behaviour%*%*%s+([%w_.]+)") or text:match("Implementing protocol%*%*%s+([%w_.]+)")
  end
end

return M
