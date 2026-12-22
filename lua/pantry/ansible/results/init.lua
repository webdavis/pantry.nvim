local hosts_words = require("pantry.ansible.results.present.hosts")
local notices = require("pantry.ansible.present.notices")
local prompt = require("pantry.ansible.results.prompt")
local runner = require("pantry.ansible.run").runner
local float = require("pantry.ansible.results.float").new()
local inventory = require("pantry.ansible.results.inventory").new()
local trust = require("pantry.ansible.trust")

local notify = function(message, level)
  vim.notify(notices.fit(message, vim.v.echospace), level)
end

local hosts = require("pantry.ansible.results.hosts").new({
  float = float,
  ask = prompt.ask,
  notify = notify,
  read = function(root, done)
    if not trust.allow(root) then
      done(nil, hosts_words.UNTRUSTED)
      return
    end
    inventory.read(runner.tool(root, "ansible-inventory"), root, done)
  end,
})

local remember = require("pantry.ansible.results.remember").new(
  require("pantry.ansible.run.store").new(vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "ansible-options.json"))
)

local made = 0

return require("pantry.ansible.results.part").new({
  runner = runner,
  badges = require("pantry.ansible.results.badges").new({
    marks = require("pantry.ansible.results.marks"),
    path = function(buf)
      return vim.fn.resolve(vim.api.nvim_buf_get_name(buf))
    end,
    resolve = vim.fn.resolve,
    tick = vim.api.nvim_buf_get_changedtick,
    digest = function(buf)
      return vim.fn.sha256(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"))
    end,
    file_digest = function(path)
      local readable, lines = pcall(vim.fn.readfile, path)
      if not readable then
        return nil
      end
      for index, line in ipairs(lines) do
        lines[index] = line:gsub("\r$", "")
      end
      return vim.fn.sha256(table.concat(lines, "\n"))
    end,
    mtime = function(path)
      local stat = vim.uv.fs_stat(path)
      return stat and stat.mtime.sec or 0
    end,
    stamp = function(path)
      local stat = vim.uv.fs_stat(path)
      return stat and ("%d.%09d"):format(stat.mtime.sec, stat.mtime.nsec) or ""
    end,
  }),
  card = require("pantry.ansible.results.card").new({
    float = float,
    diff = require("pantry.ansible.results.diff"),
    notify = notify,
  }),
  form = require("pantry.ansible.results.form").new({
    float = float,
    pick = hosts.pick,
    ask = prompt.ask,
    secret = prompt.secret,
    notify = notify,
    exists = function(root, file)
      local path = vim.startswith(file, "/") and file or vim.fs.joinpath(root, file)
      return vim.uv.fs_stat(path) ~= nil
    end,
  }),
  task = require("pantry.ansible.results.task").new({
    float = float,
    pick = hosts.pick,
    remember = remember,
    notify = notify,
    start = runner.start,
    unique = function()
      made = made + 1
      return ("%d-%d"):format(vim.fn.getpid(), made)
    end,
    lines = function(path)
      return vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
    end,
    names = function(dir)
      local names = {}
      for name in vim.fs.dir(dir) do
        names[#names + 1] = name
      end
      return names
    end,
    alive = function(pid)
      local sent, problem = vim.uv.kill(pid, 0)
      return sent == 0 or (problem or ""):find("EPERM") ~= nil
    end,
    remove = os.remove,
  }),
  source = function(buf)
    local from, to = vim.fn.line("."), vim.fn.line(".")
    if vim.api.nvim_get_mode().mode:match("^[vV\22]") then
      from = vim.fn.line("v")
      vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
    end
    return {
      path = vim.api.nvim_buf_get_name(buf),
      type = vim.b[buf].yamlect_type,
      lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false),
      from = math.min(from, to),
      to = math.max(from, to),
    }
  end,
  inventory = inventory,
  float = float,
  remember = remember,
  quickfix = require("pantry.ansible.results.quickfix"),
  notify = notify,
  root = function()
    local cwd = vim.fn.getcwd()
    return vim.fs.root(cwd .. "/", "ansible.cfg") or cwd
  end,
  executable = function(program)
    return vim.fn.executable(program) == 1
  end,
  cursor_line = function()
    return vim.api.nvim_win_get_cursor(0)[1]
  end,
})
