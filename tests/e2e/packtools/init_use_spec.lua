local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local nvim = function(home, ...)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", ... }
  local done = vim.system(argv, { env = repos.xdg(home), text = true }):wait()
  return { code = done.code, stdout = done.stdout, stderr = done.stderr }
end

local plugin = {
  "vim.g.read = (vim.g.read or 0) + 1",
  "vim.api.nvim_create_user_command('PtBar', function() vim.g.bar = true end, {})",
}

local init = function(home, repo, use, when)
  local entry = ("{ src = %q, when = %q, cmds = { 'PtBar' } }"):format(repo, when or "used")
  vim.fn.writefile({
    ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
    ("require('pantry.packtools').setup({ plugins = { %s } })"):format(entry),
    use,
  }, home .. "/init.lua")
end

t.describe("packtools plugin used in the init file", function()
  local home

  t.before_each(function()
    home = repos.home()
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("runs a command the plugin defines in its plugin files", function()
    init(home, repos.repository(home, "ptbar", { ["plugin/ptbar.lua"] = plugin }), "vim.cmd('PtBar')")

    local started = nvim(home, "+lua io.stdout:write(tostring(vim.g.bar))", "+qa")

    t.eq({ 0, "true" }, { started.code, started.stdout })
  end)

  t.it("reads the plugin files once when load() asks for the plugin", function()
    init(
      home,
      repos.repository(home, "ptbar", { ["plugin/ptbar.lua"] = plugin }),
      "require('pantry.packtools').load('ptbar')"
    )

    local started = nvim(home, "+lua io.stdout:write(vim.g.read)", "+qa")

    t.eq({ 0, "1" }, { started.code, started.stdout })
  end)

  t.it("reads the plugin files again when the init file asks with :runtime after load()", function()
    init(
      home,
      repos.repository(home, "ptbar", { ["plugin/ptbar.lua"] = plugin }),
      "require('pantry.packtools').load('ptbar') vim.cmd('runtime! plugin/ptbar.lua') vim.g.asked = vim.g.read"
    )

    local started = nvim(home, "+lua io.stdout:write(vim.g.asked .. ' ' .. vim.g.read)", "+qa")

    t.eq({ 0, "2 2" }, { started.code, started.stdout })
  end)

  t.it("runs a command of a plugin loaded at startup, and reads its files once", function()
    init(home, repos.repository(home, "ptbar", { ["plugin/ptbar.lua"] = plugin }), "vim.cmd('PtBar')", "startup")

    local started = nvim(home, "+lua io.stdout:write(tostring(vim.g.bar) .. ' ' .. vim.g.read)", "+qa")

    t.eq({ 0, "true 1" }, { started.code, started.stdout })
  end)

  t.it("reads a plugin file that is a link once when load() asks for the plugin in the init file", function()
    vim.fn.mkdir(home .. "/stow", "p")
    vim.fn.mkdir(home .. "/linked/plugin", "p")
    vim.fn.writefile(plugin, home .. "/stow/ptbar.lua")
    vim.uv.fs_symlink(home .. "/stow/ptbar.lua", home .. "/linked/plugin/ptbar.lua")
    vim.fn.writefile({
      ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
      ("require('pantry.packtools').setup({ plugins = { { dir = %q, when = 'used' } } })"):format(home .. "/linked"),
      "require('pantry.packtools').load('linked')",
    }, home .. "/init.lua")

    local started = nvim(home, "+lua io.stdout:write(vim.g.read)", "+qa")

    t.eq({ 0, "1" }, { started.code, started.stdout })
  end)
end)
