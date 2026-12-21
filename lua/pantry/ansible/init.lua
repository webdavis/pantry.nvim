local is_argv = require("pantry.validate").argv

return require("pantry.ansible.jar").new({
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
        require("pantry.folders").resolve(path, folders or {}, vim.fs, vim.uv)
      end,
    },
  },
  parts = {
    require("pantry.ansible.trust"),
    require("pantry.ansible.run"),
    require("pantry.ansible.vault"),
    require("pantry.ansible.results"),
    require("pantry.ansible.project"),
  },
})
