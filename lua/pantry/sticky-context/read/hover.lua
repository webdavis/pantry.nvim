local M = {}

local SUFFIX = { lua = "%-%>", python = "%-%>", typescript = ":", tsx = ":" }

M.target = function(fn, language, name)
  if not SUFFIX[language] then
    return nil
  end
  local explicit = fn:field("return_type")[1]
  if explicit and explicit:start() == fn:start() then
    return nil
  end
  if language == "lua" then
    for child in fn:iter_children() do
      if child:type() == "function" then
        return child
      end
    end
  end
  return name
end

local function signature(value, language)
  local suffix = SUFFIX[language]
  local without_kind = value:gsub("^%s*%([%a ]+%)%s*", "")
  local _, last = without_kind:find("%b()")
  local tail = last and without_kind:sub(last + 1)
  local result = tail and tail:match("^%s*" .. suffix .. "%s*(.+)")
  if not result and tail and suffix == ":" then
    result = tail:match("^%s*=>%s*(.+)")
  end
  if not result then
    return nil
  end
  if language == "lua" then
    result = result:gsub("\n%s*%d+%.%s*", ", "):gsub("^([%w_]+):%s+", ""):gsub(", [%w_]+:%s+", ", ")
  else
    result = result:match("[^\r\n]+")
    if language == "python" then
      result = result:gsub(":%s*%.%.%.%s*$", ""):gsub(":%s*$", "")
    end
  end
  result = result:gsub("%s+", " "):match("^%s*(.-)%s*$")
  if result ~= "" and result ~= "any" and result ~= "Any" and result ~= "unknown" and result ~= "Unknown" then
    return result
  end
end

local function code(value, language)
  if type(value) == "table" then
    value = value.value
  end
  if type(value) ~= "string" then
    return nil
  end
  if not value:find("```", 1, true) then
    return signature(value, language)
  end
  for block in value:gmatch("```[^\n]*\n(.-)```") do
    local result = signature(block, language)
    if result then
      return result
    end
  end
end

M.return_type = function(reply, language)
  local contents = type(reply) == "table" and reply.contents
  if type(contents) == "table" and not contents.value then
    for _, item in ipairs(contents) do
      local result = code(item, language)
      if result then
        return result
      end
    end
  else
    return code(contents, language)
  end
end

return M
