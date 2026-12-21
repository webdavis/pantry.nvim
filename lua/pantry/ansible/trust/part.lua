local folders = require("pantry.folders")
local words = require("pantry.ansible.present.trust")

local M = {}

local OPTION = "pantry.ansible.trusted_folders"

M.new = function(deps)
  local part = { options = { "trusted_folders" }, defaults = { trusted_folders = {} }, actions = {} }
  local answers = {}
  local trusted = {}

  part.allow = function(root, roles)
    local level = roles and "roles" or "plain"
    if answers[root] == "roles" or answers[root] == level then
      return true
    end
    if folders.holds(trusted, deps.uv.fs_realpath(root) or root) then
      return true
    end
    if deps.confirm(words.question(roles)) then
      answers[root] = level
      return true
    end
    return false
  end

  part.validate = function(opts)
    folders.resolve(OPTION, opts.trusted_folders or {}, deps.fs, deps.uv)
  end

  part.setup = function(config)
    trusted = folders.resolve(OPTION, config.trusted_folders, deps.fs, deps.uv)
  end

  part.disable = function()
    answers, trusted = {}, {}
  end

  part.health = function() end

  return part
end

return M
