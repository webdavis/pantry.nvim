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

local function signature(fn, text_of)
  local name = calls.declaration(fn)
  if not name then
    return nil
  end
  local head = argument(fn)
  if head and head:type() == "binary_operator" then
    head = head:field("left")[1]
  end
  local params = head and head:type() == "call" and head:named_child(1)
  return text_of(name) .. "/" .. (params and params:named_child_count() or 0)
end

M.inherited = function(doc, fn, text_of, resolve, done)
  local body = fn:parent()
  local owner = body and body:parent()
  local here = function(node)
    return text_of(node, doc.source)
  end
  local protocol = target(owner, here) == "defimpl" and target(fn, here) == "def" and argument(owner)
  if not protocol then
    return done(nil)
  end
  local key = signature(fn, here)
  resolve(doc, protocol, function(origin, at, reply)
    if origin.language ~= "elixir" then
      return reply(nil)
    end
    local there = function(node)
      return text_of(node, origin.source)
    end
    while at and target(at, there) ~= "defprotocol" do
      at = at:parent()
    end
    if at then
      local name = argument(at)
      for child in at:iter_children() do
        if name and child:type() == "do_block" then
          for method in child:iter_children() do
            if target(method, there) == "def" and signature(method, there) == key then
              return reply({ kind = "implements", owner = there(name) })
            end
          end
        end
      end
    end
    reply(nil)
  end, done)
end

M.can_hover = function(doc, fn, text_of)
  local body = fn:parent()
  return target(body and body:parent(), function(node)
    return text_of(node, doc.source)
  end) == "defmodule"
end

M.from_hover = function(reply)
  local contents = type(reply) == "table" and reply.contents
  local text = type(contents) == "table" and contents.value or contents
  if type(text) == "string" then
    return text:match("Implementing behaviour%*%*%s+([%w_.]+)") or text:match("Implementing protocol%*%*%s+([%w_.]+)")
  end
end

return M
