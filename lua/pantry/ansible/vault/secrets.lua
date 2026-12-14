local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local secrets = {}
  local known = {}

  local key = function(root, label)
    return root .. "\n" .. label
  end

  secrets.source = function(root, label)
    if deps.has_password_source(root) then
      return {}
    end
    local password = known[key(root, label)] or deps.ask(words.ask(label))
    if password == "" then
      return nil
    end
    known[key(root, label)] = password
    return { password = password }
  end

  secrets.forget = function(root, label)
    known[key(root, label)] = nil
  end

  secrets.clear = function()
    known = {}
  end

  return secrets
end

return M
