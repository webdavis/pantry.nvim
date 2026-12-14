local M = {}

local KEYS = { vault_password_file = true, vault_identity_list = true }

M.has_password_source = function(env, cfg)
  if (env.ANSIBLE_VAULT_PASSWORD_FILE or "") ~= "" or (env.ANSIBLE_VAULT_IDENTITY_LIST or "") ~= "" then
    return true
  end
  local section
  for _, line in ipairs(cfg) do
    section = line:match("^%s*%[(.-)%]") or section
    local key, value = line:match("^%s*([%w_]+)%s*[=:]%s*(.-)%s*$")
    if section == "defaults" and KEYS[key] and value ~= "" then
      return true
    end
  end
  return false
end

return M
