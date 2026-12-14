local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local secrets = {}
  local known = {}

  local key = function(root, label)
    return root .. "\n" .. label
  end

  -- Ansible strips the spaces around a password. A line break would end the password early.
  local ask = function(label, new)
    local password = vim.trim(deps.ask(words.ask(label)))
    if password == "" then
      return nil, { none = true }
    elseif password:find("[\r\n]") then
      return nil, { line_break = true }
    elseif new and vim.trim(deps.ask(words.ask_again())) ~= password then
      return nil, { differ = true }
    end
    return password
  end

  secrets.source = function(root, label, new)
    if deps.has_password_source(root) then
      return {}
    end
    local password, problem = known[key(root, label)], nil
    if not password then
      password, problem = ask(label, new)
    end
    if not password then
      return nil, problem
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
