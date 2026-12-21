local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local secrets = {}
  local known = {}

  local key = function(root, label)
    return root .. "\n" .. label
  end

  -- Ansible strips the spaces around a password. A line break would end the password early.
  local ask = function(prompt, new)
    local password = vim.trim(deps.ask(prompt))
    if password == "" then
      return nil, { none = true }
    elseif password:find("[\r\n]") then
      return nil, { line_break = true }
    elseif new and vim.trim(deps.ask(words.ask_again())) ~= password then
      return nil, { differ = true }
    end
    return password
  end

  secrets.source = function(root, label, new, automatic)
    if not deps.allow(root, automatic) then
      return nil, { untrusted = true }
    end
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

  secrets.pick_label = function(root)
    local labels = deps.identities(root)
    if #labels == 1 then
      return labels[1]
    end
    local picked = vim.trim(deps.input(words.ask_id(labels), labels[1]))
    if picked ~= "" and not vim.tbl_contains(labels, picked) then
      return nil, words.unknown_id(picked, labels)
    end
    return picked ~= "" and picked or nil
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
