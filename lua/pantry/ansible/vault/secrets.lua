local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local secrets = {}
  local known = {}

  local key = function(root, label)
    return root .. "\n" .. label
  end

  local ask = function(prompt, new)
    local password = deps.ask(prompt)
    if password == "" then
      return nil, { none = true }
    elseif new and deps.ask(words.ask_again()) ~= password then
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
      password, problem = ask(words.ask(label), new)
    end
    if not password then
      return nil, problem
    end
    known[key(root, label)] = password
    return { password = password }
  end

  secrets.new_password = function(label)
    return ask(words.ask_new(label), true)
  end

  secrets.remember = function(root, label, password)
    known[key(root, label)] = password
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
