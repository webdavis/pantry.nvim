local text = require("pantry.ansible.vault.core.text")

local M = {}

local KEY = "^(%s*%-?%s*)([^%s#][^#]-)%s*:%s+!vault%s*[|>]?[-+]?%s*$"

local vault_text = function(line)
  return line:match("^%s*%$ANSIBLE_VAULT;") ~= nil or line:match("^%s*%x+%s*$") ~= nil
end

M.at = function(lines, row)
  local top = row
  while top >= 1 and not lines[top]:match(KEY) do
    if not vault_text(lines[top]) then
      return nil
    end
    top = top - 1
  end
  if top < 1 then
    return nil
  end
  local prefix, key = lines[top]:match(KEY)
  local last = top
  while lines[last + 1] and #lines[last + 1]:match("^%s*") > #prefix and vault_text(lines[last + 1]) do
    last = last + 1
  end
  local vault = {}
  for index = top + 1, last do
    vault[#vault + 1] = vim.trim(lines[index])
  end
  local label = vault[1] and text.label(vault[1])
  if row > last or not label then
    return nil
  end
  local indent = lines[top + 1]:match("^%s*")
  return { row = top, last = last, prefix = prefix, key = key, label = label, vault = vault, indent = indent }
end

M.block = function(prefix, key, vault, indent)
  local lines = { prefix .. key .. ": !vault |" }
  for _, line in ipairs(vault) do
    lines[#lines + 1] = indent .. line
  end
  return lines
end

local PLAIN = "^(%s*%-?%s*)([^%s#][^#:]-)%s*:%s+(.-)%s*$"
local ESCAPES = { ['"'] = '"', ["\\"] = "\\", n = "\n", t = "\t" }

local unquote = function(rest)
  local double = rest:match('^"(.*)"$')
  if double then
    return (double:gsub("\\(.)", ESCAPES))
  end
  local single = rest:match("^'(.*)'$")
  if single then
    return (single:gsub("''", "'"))
  end
  if not rest:match("^[\"'!&*|>{%[@`]") then
    return (rest:gsub("%s+#.*$", ""))
  end
end

M.plain = function(line)
  local prefix, key, rest = line:match(PLAIN)
  local value = rest and rest ~= "" and unquote(rest)
  if value then
    return { prefix = prefix, key = key, value = value }
  end
end

return M
