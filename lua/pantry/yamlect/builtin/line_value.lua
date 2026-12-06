local lpeg = vim.lpeg
local P, S, V, C, Ct = lpeg.P, lpeg.S, lpeg.V, lpeg.C, lpeg.Ct
local M = {}

local single_text = (P("''") + (P(1) - P("'"))) ^ 0
local double_text = (P("\\") * P(1) + (P(1) - S('"\\'))) ^ 0
local line_end = S(" \t\r") ^ 0 * (P("#") * P(1) ^ 0) ^ -1 * -P(1)
local quoted_scalar = (P("'") * C(single_text) * P("'") + P('"') * C(double_text) * P('"')) * line_end
local quoted_field = P("'") * single_text * P("'") + P('"') * double_text * P('"')

local entry = P({
  "entry",
  entry = (quoted_field + V("list") + V("map") + (P(1) - S(",[]{}'\"#"))) ^ 1,
  list = P("[") * (V("entry") + P(",")) ^ 0 * P("]"),
  map = P("{") * (V("entry") + P(",")) ^ 0 * P("}"),
})

M.flow = function(open, close)
  return P(open) * Ct((C(entry) + P(",")) ^ 0) * P(close) * line_end
end

M.scalar = function(text)
  text = text:match("^%s*!!%S+%s*(.*)$") or text
  local start = text:find("%S")
  if not start or text:find("^#", start) then
    return nil
  end
  if text:find("^['\"]", start) then
    return quoted_scalar:match(text, start), true
  end
  if text:find("^%[", start) then
    return text:sub(start)
  end
  local comment = text:find("%s+#", start)
  return comment and text:sub(start, comment - 1) or text:match("^(.-)%s*$", start)
end

M.top_level = function(lines, row, prefix)
  local line = lines[row]
  if not vim.startswith(line, prefix) then
    return nil
  end
  local value, quoted = M.scalar(line:sub(#prefix + 1))
  if value ~= nil then
    return value, quoted
  end
  local following = lines[row + 1]
  if following and following:find("^%s+%S") then
    return M.scalar(following)
  end
end

return M
