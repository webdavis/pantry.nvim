local is_argv = require("pantry.validate").argv

return require("pantry.ansible.jar").new({
  actions = require("pantry.ansible.actions"),
  options = {
    command = {
      validate = function(path, command)
        vim.validate(path, command, function(value)
          return value == nil or (type(value) == "string" and value ~= "") or is_argv(value)
        end, "a program name or a list of words")
      end,
    },
    trusted_folders = {
      default = {},
      validate = function(path, folders)
        if folders ~= nil then
          require("pantry.folders").resolve(path, folders, vim.fs, vim.uv)
        end
      end,
    },
  },
  -- Each call answers with its function until the parts load; a call without one loads them.
  api = {
    status = function()
      return ""
    end,
    completions = function() end,
    omnifunc = false,
  },
  -- A killed Neovim leaves the playbooks of its queries in the projects, so each setup removes them.
  sweep = function()
    require("pantry.ansible.project.leftovers").sweep()
  end,
  parts = function()
    return {
      require("pantry.ansible.highlights"),
      require("pantry.ansible.trust"),
      require("pantry.ansible.run"),
      require("pantry.ansible.vault"),
      require("pantry.ansible.results"),
      require("pantry.ansible.project"),
    }
  end,
})
