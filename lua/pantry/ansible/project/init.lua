local here = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))
local yaml = require("pantry.ansible.project.yaml")

local ask = require("pantry.ansible.project.ask").new({
  no_vault = vim.fs.joinpath(here, "no-vault-password"),
  vars_plugins = vim.fs.joinpath(here, "plugins", "vars"),
  facts = function(root)
    return {
      root = root,
      uv_lock = vim.uv.fs_stat(vim.fs.joinpath(root, "uv.lock")) ~= nil,
      venv = vim.fn.isdirectory(vim.fs.joinpath(root, ".venv", "bin")) == 1,
    }
  end,
})

local leftovers = require("pantry.ansible.project.leftovers").new({
  dir = vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "ansible-eval"),
  pid = vim.fn.getpid,
  alive = function(pid)
    return vim.uv.kill(pid, 0) == 0
  end,
})

return require("pantry.ansible.project.part").new({
  files = require("pantry.ansible.project.files").new(yaml),
  ask = ask,
  inspect = require("pantry.ansible.project.inspect").new({
    ask = ask,
    quiet = vim.fs.joinpath(here, "quiet"),
    tag = function()
      return "pantry_"
        .. vim.uv.random(8):gsub(".", function(byte)
          return ("%02x"):format(byte:byte())
        end)
    end,
    pid = vim.fn.getpid,
    write_file = leftovers.write,
    remove = leftovers.remove,
  }),
  sweep = leftovers.sweep,
  float = require("pantry.ansible.project.float").new(),
  list = require("pantry.ansible.project.listview").new(),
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
