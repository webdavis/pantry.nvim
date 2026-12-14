local here = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))
local yaml = require("pantry.ansible.project.yaml")

return require("pantry.ansible.project.part").new({
  files = require("pantry.ansible.project.files").new(yaml),
  ask = require("pantry.ansible.project.ask").new({
    no_vault = vim.fs.joinpath(here, "no-vault-password"),
    facts = function(root)
      return {
        root = root,
        uv_lock = vim.uv.fs_stat(vim.fs.joinpath(root, "uv.lock")) ~= nil,
        venv = vim.fn.isdirectory(vim.fs.joinpath(root, ".venv", "bin")) == 1,
      }
    end,
  }),
  quiet = vim.fs.joinpath(here, "quiet"),
  float = require("pantry.ansible.project.float").new(),
  yaml = yaml.available,
  keys = require("pantry.keys"),
  root = function(path)
    return vim.fs.root(path, "ansible.cfg") or vim.fs.dirname(path)
  end,
  notify = function(message, level)
    vim.notify(message, level)
  end,
  width = function()
    return vim.v.echospace
  end,
})
