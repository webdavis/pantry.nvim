local M = {}

local FALLBACK_KIND = "block"
local JS_FUNCTIONS = {
  abstract_method_signature = true,
  arrow_function = true,
  function_declaration = true,
  function_expression = true,
  function_signature = true,
  generator_function = true,
  generator_function_declaration = true,
  method_definition = true,
  method_signature = true,
}
local FUNCTIONS = {
  go = { function_declaration = true, method_declaration = true, method_elem = true, func_literal = true },
  javascript = JS_FUNCTIONS,
  ruby = { method = true, singleton_method = true },
  tsx = JS_FUNCTIONS,
  typescript = JS_FUNCTIONS,
  zig = { function_declaration = true },
}

local ELIXIR_FUNCTIONS = { def = true, defp = true, defmacro = true, defmacrop = true }
local ELIXIR_CALLBACKS = { callback = true, macrocallback = true }

local function elixir_function(node, source, text_of)
  local names = ELIXIR_FUNCTIONS
  if node:type() == "unary_operator" then
    names = ELIXIR_CALLBACKS
    node = node:field("operand")[1]
  end
  local target = node and node:type() == "call" and node:field("target")[1]
  return target and target:type() == "identifier" and names[text_of(target, source)]
end

local from_list = function(list)
  return function(node)
    return list[node:type()]
  end
end

local from_folds = function(folds, root, source, row)
  local folded = {}
  for id, node in folds:iter_captures(root, source, row, row and row + 1) do
    if folds.captures[id] == "fold" then
      folded[node:id()] = true
    end
  end
  return function(node)
    return folded[node:id()] and FALLBACK_KIND or nil
  end
end

local spans_lines = function(node)
  local first, _, last = node:range()
  return node:named() and last > first and FALLBACK_KIND or nil
end

M.new = function(sources)
  local kinds = {}

  kinds.at = function(language, root, source, row)
    local list = sources.list(language)
    if list then
      return from_list(list)
    end
    local folds = sources.folds(language)
    local fallback = folds and from_folds(folds, root, source, row) or spans_lines
    if language == "elixir" then
      return function(node)
        return elixir_function(node, source, sources.text_of) and "function" or fallback(node)
      end
    end
    local functions = FUNCTIONS[language]
    if functions then
      return function(node)
        return functions[node:type()] and "function" or fallback(node)
      end
    end
    return fallback
  end

  return kinds
end

return M
