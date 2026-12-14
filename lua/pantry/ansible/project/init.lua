return require("pantry.ansible.project.part").new({
  files = require("pantry.ansible.project.files").new(require("pantry.ansible.project.yaml")),
  yaml = require("pantry.ansible.project.yaml").available,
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
