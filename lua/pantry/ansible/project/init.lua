local folders = require("pantry.folders")
local here = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))
local trust = require("pantry.ansible.trust")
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
  approved = trust.approved,
  own = function(tool, root)
    local path = vim.fn.exepath(tool)
    local real = path ~= "" and vim.uv.fs_realpath(path)
    local inside = vim.uv.fs_realpath(root) or root
    if real and not folders.is_under(path, inside) and not folders.is_under(real, inside) then
      return { path }
    end
  end,
})

local leftovers = require("pantry.ansible.project.leftovers").new({
  dir = vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "ansible-eval"),
  pid = vim.fn.getpid,
  alive = function(pid)
    return vim.uv.kill(pid, 0) == 0
  end,
})

local files = require("pantry.ansible.project.files").new(yaml)

return require("pantry.ansible.project.part").new({
  files = files,
  indexes = require("pantry.ansible.project.indexes").new({
    files = files,
    now = vim.uv.hrtime,
    defer = function(run)
      vim.defer_fn(run, 0)
    end,
  }),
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
  beside = require("pantry.ansible.project.beside").new(),
  omni = require("pantry.ansible.project.omni").new(),
  diagnostics = require("pantry.ansible.project.diagnostics").new({ defer = require("pantry.defer")(vim.defer_fn) }),
  terminal = function(lines)
    vim.cmd.tabnew()
    local buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    return function(argv)
      if vim.api.nvim_buf_is_valid(buf) then
        vim.bo[buf].modifiable, vim.bo[buf].modified = true, false
        return vim.api.nvim_buf_call(buf, function()
          return vim.fn.jobstart(argv, { term = true })
        end)
      end
    end
  end,
  yaml = yaml.available,
  root = function(path)
    return vim.fs.root(path, "ansible.cfg") or vim.fs.dirname(path)
  end,
  trust = trust,
  notify = function(message, level)
    vim.notify(message, level)
  end,
  width = function()
    return vim.v.echospace
  end,
})
