local M = {}

local defaults = function(cfg, wanted)
  local section
  for _, line in ipairs(cfg) do
    section = line:match("^%s*%[(.-)%]") or section
    local key, value = line:match("^%s*([%w_]+)%s*[=:]%s*(.-)%s*$")
    if section == "defaults" and key == wanted and value ~= "" then
      return value
    end
  end
end

local set = function(value)
  return (value or "") ~= "" and value or nil
end

M.has_password_source = function(env, cfg)
  return (
    set(env.ANSIBLE_VAULT_PASSWORD_FILE)
    or set(env.ANSIBLE_VAULT_IDENTITY_LIST)
    or defaults(cfg, "vault_password_file")
    or defaults(cfg, "vault_identity_list")
  ) ~= nil
end

M.password_file = function(env, cfg)
  return set(env.ANSIBLE_VAULT_PASSWORD_FILE) or defaults(cfg, "vault_password_file")
end

M.identities = function(env, cfg)
  local list = set(env.ANSIBLE_VAULT_IDENTITY_LIST) or defaults(cfg, "vault_identity_list") or ""
  local found = {}
  for entry in list:gmatch("[^,]+") do
    found[#found + 1] = vim.trim(entry):match("^([^@]+)@")
  end
  return #found > 0 and found or { "default" }
end

return M
