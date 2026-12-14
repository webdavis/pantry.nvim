local words = require("pantry.ansible.project.core.words")

local M = {}

local NOT_VARIABLES = {}
for _, word in ipairs({
  "and",
  "or",
  "not",
  "in",
  "is",
  "if",
  "else",
  "elif",
  "true",
  "false",
  "none",
  "True",
  "False",
  "None",
  "for",
  "endfor",
  "endif",
  "set",
  "endset",
  "macro",
  "endmacro",
  "call",
  "endcall",
  "filter",
  "endfilter",
  "with",
  "endwith",
  "include",
  "import",
  "from",
  "as",
  "block",
  "endblock",
  "extends",
  "raw",
  "endraw",
  "do",
  "break",
  "continue",
  "without",
  "context",
  "ignore",
  "missing",
  "recursive",
  "autoescape",
  "endautoescape",
  "trans",
  "endtrans",
  "pluralize",
  "loop",
  "self",
  "varargs",
  "kwargs",
  "caller",
  "super",
  "range",
  "lookup",
  "query",
  "q",
  "dict",
  "lipsum",
  "cycler",
  "joiner",
  "namespace",
  "now",
  "undef",
}) do
  NOT_VARIABLES[word] = true
end

local GUARDS = {
  "^%s*|%s*default%f[^%w_]",
  "^%s*|%s*d%f[^%w_]",
  "^%s*is%s+not%s+defined",
  "^%s*is%s+defined",
  "^%s*is%s+undefined",
  "^%s*|%s*mandatory%f[^%w_]",
}

local skip_chain = function(text, at)
  while true do
    local attribute = text:match("^%s*%.%s*[%a_][%w_]*()", at)
    if attribute then
      at = attribute
    elseif text:match("^%s*%[", at) then
      local depth = 0
      local stop = at
      for index = at, #text do
        local char = text:sub(index, index)
        depth = depth + (char == "[" and 1 or char == "]" and -1 or 0)
        stop = index + 1
        if char == "]" and depth == 0 then
          break
        end
      end
      at = stop
    else
      return at
    end
  end
end

local guarded = function(text, at)
  local rest = text:sub(skip_chain(text, at))
  for _, pattern in ipairs(GUARDS) do
    if rest:find(pattern) then
      return true
    end
  end
  return false
end

M.names = function(expression)
  local found = {}
  local at = 1
  local previous = ""
  while at <= #expression do
    local char = expression:sub(at, at)
    if char == "'" or char == '"' then
      local close = expression:find(char, at + 1, true)
      at = (close or #expression) + 1
      previous = "string"
    elseif char:match("[%a_]") then
      local word, stop = expression:match("^([%a_][%w_]*)()", at)
      local kwarg = expression:match("^%s*=[^=]", stop) ~= nil
      if previous ~= "." and previous ~= "|" and previous ~= "is" and not NOT_VARIABLES[word] and not kwarg then
        found[#found + 1] = { name = word, start = at, stop = stop - 1, guarded = guarded(expression, stop) }
      end
      previous = (word == "not" and previous == "is") and "is" or word
      at = stop
    elseif char:match("%d") then
      at = expression:match("^[%d%.]+()", at)
      previous = "number"
    elseif char:match("%s") then
      at = at + 1
    else
      previous = char
      at = at + 1
    end
  end
  return found
end

M.locals = function(text)
  local found = {}
  for statement in text:gmatch("{%%%-?(.-)%-?%%}") do
    local targets = statement:match("^%s*for%s+(.-)%s+in%s")
      or statement:match("^%s*set%s+([%w_%s,]+)")
      or statement:match("^%s*with%s+([%w_]+)%s*=")
      or statement:match("^%s*import%s+.-%s+as%s+([%w_]+)")
      or statement:match("^%s*from%s+.-%s+import%s+(.+)$")
    for name in (targets or ""):gmatch("[%a_][%w_]*") do
      if name ~= "as" then
        found[name] = true
      end
    end
    local args = statement:match("^%s*macro%s+[%w_]+%s*%((.-)%)")
    for name in (args or ""):gmatch("([%a_][%w_]*)%s*[=,]?") do
      found[name] = true
    end
    local macro = statement:match("^%s*macro%s+([%w_]+)")
    if macro then
      found[macro] = true
    end
  end
  return found
end

M.spans = function(text)
  local spans = {}
  local at = 1
  while true do
    local open = text:find("{[{%%]", at)
    if not open then
      return spans
    end
    local close = text:sub(open + 1, open + 1) == "{" and "}}" or "%}"
    local stop = text:find(close, open + 2, true)
    spans[#spans + 1] = { start = open + 2, stop = (stop or #text + 1) - 1 }
    at = (stop or #text) + 2
  end
end

M.uses = function(text, bare)
  local spans = bare and { { start = 1, stop = #text } } or M.spans(text)
  local found = {}
  for _, span in ipairs(spans) do
    local expression = text:sub(span.start, span.stop)
    if bare then
      expression = expression:gsub("[{}]", " ")
    end
    for _, name in ipairs(M.names(expression)) do
      name.start, name.stop = name.start + span.start - 1, name.stop + span.start - 1
      found[#found + 1] = name
    end
  end
  return found
end

M.at = function(line, col)
  for _, span in ipairs(M.spans(line)) do
    if col >= span.start - 2 and col <= span.stop + 2 then
      return vim.trim((line:sub(span.start, span.stop):gsub("^%-", ""):gsub("%-$", "")))
    end
  end
  local key, value = line:match("^%s*%-?%s*([%w_]+):%s*(.-)%s*$")
  if key and words.BARE[key] and value ~= "" then
    return (value:gsub("^([\"'])(.*)%1$", "%2"))
  end
  local start = col
  while start > 1 and line:sub(start - 1, start - 1):match("[%w_]") do
    start = start - 1
  end
  return line:match("^[%a_][%w_]*", start)
end

return M
