local M = {}

M.named_like_vault = function(name)
  local stem = name:match("^(.*)%.ya?ml$") or not name:find(".", 1, true) and name
  return stem and vim.tbl_contains(vim.split(stem, "[._-]"), "vault")
end

local holds_values = function(lines)
  for _, line in ipairs(lines) do
    if not (line:match("^%s*$") or line:match("^%s*#") or line:match("^%-%-%-") or line:match("^%.%.%.")) then
      return true
    end
  end
  return false
end

local has_inline_vault = function(lines)
  for _, line in ipairs(lines) do
    if line:match("!vault") then
      return true
    end
  end
  return false
end

M.warns = function(name, lines)
  return M.named_like_vault(name)
    and not (lines[1] or ""):match("^%$ANSIBLE_VAULT;")
    and not has_inline_vault(lines)
    and holds_values(lines)
end

return M
