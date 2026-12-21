local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local REPO = vim.fn.getcwd()
local QUESTION = "is not a trusted folder"

-- A project whose vault password script leaves a MARK file each time it runs.
local marked = function()
  local root = v.project({
    ["a.yml"] = v.VAULTS.default,
    ["b.yml"] = v.VAULTS.default,
    ["ansible.cfg"] = { "[defaults]", "vault_password_file = pw.sh" },
    ["pw.sh"] = { "#!/bin/sh", 'touch "$(dirname "$0")/MARK-ran"', "echo " .. v.PASSWORD },
  })
  vim.fn.setfperm(root .. "/pw.sh", "rwxr-xr-x")
  return root
end

local marks = function(root)
  return vim.tbl_map(vim.fs.basename, vim.fn.glob(root .. "/MARK-*", true, true))
end

-- Starts an editor as a user does, with its own folders, the jar on and no folder trusted.
local editor = function(args, opts)
  local home = vim.fn.tempname()
  local init = home .. "/init.lua"
  vim.fn.mkdir(home, "p")
  vim.fn.writefile({
    ("dofile(%q)"):format(REPO .. "/scripts/minimal_init.lua"),
    "require('pantry').setup({ yamlect = {}, ansible = {} })",
  }, init)
  local env = { TMPDIR = home }
  for _, kind in ipairs({ "state", "data", "cache", "config" }) do
    env["XDG_" .. kind:upper() .. "_HOME"] = home .. "/" .. kind
  end
  return vim.list_extend({ vim.v.progpath, "--clean", "-n", "-i", "NONE", "-u", init }, args),
    vim.tbl_extend("force", env, opts or {})
end

local tui = function(files)
  local socket = n.new_pipename()
  local argv, env = editor(vim.list_extend({ "--listen", socket }, files))
  local screen = { text = "" }
  screen.job = vim.fn.jobstart(argv, {
    pty = true,
    width = 200,
    height = 40,
    cwd = REPO,
    env = env,
    on_stdout = function(job, data)
      local chunk = table.concat(data, "\n")
      screen.text = screen.text .. chunk
      -- The editor asks the terminal where its cursor is, and waits for the answer before it reads keys.
      if chunk:find("\27[6n", 1, true) then
        vim.fn.chansend(job, "\27[1;1R")
      end
    end,
  })
  assert(vim.wait(10000, function()
    local connected, channel = pcall(vim.fn.sockconnect, "pipe", socket, { rpc = true })
    screen.channel = connected and channel or nil
    return screen.channel ~= nil
  end, 20))
  screen.request = function(...)
    return vim.rpcrequest(screen.channel, ...)
  end
  screen.lua = function(code, ...)
    return screen.request("nvim_exec_lua", code, { ... })
  end
  screen.type = function(keys)
    vim.fn.chansend(screen.job, keys)
  end
  screen.ready = function()
    assert(vim.wait(10000, function()
      local mode = screen.request("nvim_get_mode")
      return mode.mode == "n" and not mode.blocking and screen.lua("return vim.v.vim_did_enter") == 1
    end, 50))
  end
  screen.wait_asked = function()
    local prompt
    assert(
      vim.wait(30000, function()
        prompt = screen.lua("return vim.fn.getcmdtype() == '@' and vim.fn.getcmdprompt() or ''")
        return prompt ~= ""
      end, 20),
      "waited for the question"
    )
    return prompt
  end
  screen.wait_decrypted = function(path)
    assert(
      vim.wait(30000, function()
        return screen.lua("return vim.b.pantry_ansible_vault == true and vim.api.nvim_buf_get_name(0) == ...", path)
      end, 50),
      "waited for " .. path
    )
  end
  screen.stop = function()
    vim.fn.jobstop(screen.job)
    vim.fn.jobwait({ screen.job }, 5000)
  end
  return screen
end

t.describe("ansible vault question in a terminal", function()
  Helpers.new_child()

  t.it("nvim a.yml b.yml asks once for both vaults of one project", function()
    v.needs_ansible()
    local root = marked()
    local screen = tui({ root .. "/a.yml", root .. "/b.yml" })

    screen.wait_asked()
    screen.type("y\r")
    screen.wait_decrypted(root .. "/a.yml")
    screen.type(":next\r")
    screen.wait_decrypted(root .. "/b.yml")
    local mode = screen.request("nvim_get_mode").mode
    local lines = screen.lua("return vim.api.nvim_buf_get_lines(0, 0, -1, false)")
    screen.stop()

    eq({ "n", v.SECRETS.default, { "MARK-ran" } }, { mode, lines, marks(root) })
  end)

  t.it("keys typed before the question do not answer it, and Escape and Ctrl-C answer no", function()
    v.needs_ansible()
    local root = marked()
    local screen = tui({})
    screen.ready()

    screen.type(":edit " .. root .. "/a.yml\ry\r")
    local asked = screen.wait_asked()
    screen.type("\27")
    screen.ready()
    local escaped = screen.lua("return { vim.api.nvim_buf_get_lines(0, 0, -1, false), vim.v.errmsg }")
    local after_escape = marks(root)
    screen.type(":Ansible trust\r")
    screen.wait_asked()
    screen.type("\3")
    screen.ready()
    local interrupted = screen.lua("return { vim.api.nvim_buf_get_lines(0, 0, -1, false), vim.v.errmsg }")
    screen.stop()

    t.matches(QUESTION, asked)

    eq({ { v.VAULTS.default, "" }, {} }, { escaped, after_escape })
    eq({ { v.VAULTS.default, "" }, {} }, { interrupted, marks(root) })
  end)

  t.it("the question shows under :silent", function()
    v.needs_ansible()
    local root = marked()
    local screen = tui({})
    screen.ready()

    screen.type(":silent edit " .. root .. "/a.yml\r")
    screen.wait_asked()
    local shown = assert(vim.wait(10000, function()
      return screen.text:find(QUESTION, 1, true) ~= nil
    end, 20))
    screen.type("\27")
    screen.ready()
    local lines = screen.lua("return vim.api.nvim_buf_get_lines(0, 0, -1, false)")
    screen.stop()

    eq({ true, v.VAULTS.default, {} }, { shown, lines, marks(root) })
  end)

  t.it("nvim --headless with a vault asks nothing, runs nothing and quits by itself", function()
    v.needs_ansible()
    local root = marked()
    local argv, env = editor({ "--headless", root .. "/a.yml", "+qa!" })

    local result = vim.system(argv, { cwd = REPO, env = env }):wait(30000)

    eq({ 0, {} }, { result.code, marks(root) })
  end)
end)
