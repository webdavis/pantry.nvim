return require("pantry.ansible.run.part").new({
  terminal = require("pantry.ansible.run.terminal"),
  now = os.time,
  notify = function(message, level)
    vim.notify(message, level)
  end,
  confirm = function(question)
    return vim.fn.confirm(question, "&Yes\n&No", 2) == 1
  end,
  ask = function(prompt, done)
    vim.ui.input({ prompt = prompt }, done)
  end,
  write_file = function(path, lines)
    vim.fn.writefile(lines, path)
  end,
  runnable = function(path)
    local ran, process = pcall(vim.system, { path, "--version" })
    return ran and process:wait(30000).code == 0
  end,
  remove = os.remove,
  executable = function(program)
    return vim.fn.executable(program) == 1
  end,
  yamlect = function()
    local yamlect = package.loaded["pantry.yamlect"]
    return yamlect ~= nil and yamlect.is_enabled()
  end,
  root = function(path)
    path = path ~= "" and path or vim.fn.getcwd() .. "/"
    return vim.fs.root(path, "ansible.cfg") or vim.fs.dirname(path)
  end,
  facts = function(root)
    return {
      root = root,
      uv_lock = vim.uv.fs_stat(vim.fs.joinpath(root, "uv.lock")) ~= nil,
      venv = vim.fn.isdirectory(vim.fs.joinpath(root, ".venv", "bin")) == 1,
    }
  end,
})
