local folders = require("pantry.folders")
local words = require("pantry.ansible.present.trust")

local M = {}

local OPTION = "pantry.ansible.trusted_folders"

M.new = function(deps)
  local part = { options = { "trusted_folders" }, defaults = { trusted_folders = {} }, actions = {} }
  local answers, refused, trusted = {}, {}, {}

  local ask = function(real, automatic)
    if deps.confirm(words.question(deps.display(real))) then
      answers[real] = true
      return true
    end
    -- A no to opening a file holds for every vault opened after it, so a session or :argdo asks once.
    refused[real] = refused[real] or automatic
    return false
  end

  part.approved = function(root)
    local real = deps.uv.fs_realpath(root)
    return real ~= nil and (answers[real] == true or folders.holds(trusted, real))
  end

  -- Opening a file is automatic: it asks only if no earlier automatic question was refused.
  part.allow = function(root, automatic)
    local real = deps.uv.fs_realpath(root)
    if part.approved(root) then
      -- Used trust outlives the folder leaving trusted_folders, so an open vault still saves.
      answers[real] = true
      return true
    end
    if not real or (automatic and refused[real]) then
      return false
    end
    return ask(real, automatic)
  end

  part.actions.trust = {
    desc = "Let the jar run the programs of this project until Neovim quits",
    run = function(buf)
      local root = deps.root(buf)
      local real = deps.uv.fs_realpath(root)
      if part.approved(root) then
        deps.notify(words.already(deps.display(real)), vim.log.levels.INFO)
      elseif real and ask(real) then
        deps.notify(words.approved(deps.display(real)), vim.log.levels.INFO)
      end
    end,
  }

  part.validate = function(opts)
    folders.resolve(OPTION, opts.trusted_folders or {}, deps.fs, deps.uv)
  end

  part.setup = function(config)
    trusted = folders.resolve(OPTION, config.trusted_folders, deps.fs, deps.uv)
  end

  part.disable = function()
    trusted = {}
  end

  part.health = function() end

  return part
end

return M
