local words = require("pantry.ansible.present.trust")

local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {} }
  local answers = {}

  part.allow = function(root, roles)
    local level = roles and "roles" or "plain"
    if answers[root] == "roles" or answers[root] == level then
      return true
    end
    if deps.confirm(words.question(roles)) then
      answers[root] = level
      return true
    end
    return false
  end

  part.validate = function() end

  part.setup = function() end

  part.disable = function()
    answers = {}
  end

  part.health = function() end

  return part
end

return M
