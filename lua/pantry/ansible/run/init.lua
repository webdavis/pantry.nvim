local here = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))

return require("pantry.ansible.run.part").new({
  view = require("pantry.ansible.run.view"),
  terminal = require("pantry.ansible.run.terminal"),
  feed = require("pantry.ansible.run.feed"),
  store = require("pantry.ansible.run.store").new(
    vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "ansible-runs.json")
  ),
  callbacks = vim.fs.normalize(vim.fs.joinpath(here, "..", "callback")),
  tempname = vim.fn.tempname,
  later = function(work, delay)
    vim.defer_fn(work, delay)
  end,
  redraw = function()
    vim.cmd.redrawstatus({ bang = true })
  end,
  ansible_config = function(root)
    local cfg = vim.fs.joinpath(root, "ansible.cfg")
    return {
      root = root,
      env = vim.env.ANSIBLE_CALLBACK_PLUGINS,
      cfg = vim.fn.filereadable(cfg) == 1 and vim.fn.readfile(cfg) or {},
    }
  end,
  now = os.time,
  stamp = function(path)
    local stat = vim.uv.fs_stat(path)
    return stat and ("%d.%09d"):format(stat.mtime.sec, stat.mtime.nsec) or ""
  end,
  notify = function(message, level)
    vim.notify(message, level)
  end,
  confirm = function(question)
    vim.cmd.echohl("Question")
    local asked, answer = pcall(vim.fn.input, question .. " [y/N] ")
    vim.cmd.echohl("None")
    return asked and answer:lower():match("^y") ~= nil
  end,
  ask = function(prompt, done)
    vim.ui.input({ prompt = prompt }, done)
  end,
  write_file = function(path, lines)
    vim.fn.writefile(lines, path)
  end,
  width = function()
    return vim.v.echospace
  end,
  typing = require("pantry.ansible.run.typing"),
  idle = function()
    return vim.api.nvim_get_mode().mode == "n" and vim.fn.getchar(1) == 0
  end,
  approved = require("pantry.ansible.trust").approved,
  runnable = function(path)
    local ran, process = pcall(vim.system, { path, "--version" })
    return ran and process:wait(30000).code == 0
  end,
  remove = os.remove,
  buffers = function()
    return vim.tbl_map(
      function(buf)
        return { buf = buf, name = vim.api.nvim_buf_get_name(buf), modified = vim.bo[buf].modified }
      end,
      vim.tbl_filter(function(buf)
        return vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == ""
      end, vim.api.nvim_list_bufs())
    )
  end,
  save = function(bufs)
    for _, buf in ipairs(bufs) do
      local saved = pcall(vim.api.nvim_buf_call, buf, function()
        vim.cmd("silent update")
      end)
      if not saved or vim.bo[buf].modified then
        return vim.fs.basename(vim.api.nvim_buf_get_name(buf))
      end
    end
  end,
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
