local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local nvim = function(home, ...)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", ... }
  local done = vim.system(argv, { env = repos.xdg(home), text = true }):wait()
  return { code = done.code, stdout = done.stdout }
end

local init = function(home, plugin)
  vim.fn.writefile({
    ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
    ("require('pantry.packtools').setup({ plugins = { %s } })"):format(plugin),
    "vim.wait(50)",
  }, home .. "/init.lua")
end

t.describe("packtools first install from an init file", function()
  local home

  t.before_each(function()
    home = repos.home()
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("runs a Lua build once the plugin's own commands exist", function()
    local repo = repos.repository(home, "fbuilt", {
      ["plugin/fbuilt.lua"] = { "vim.api.nvim_create_user_command('PtBuilt', function() end, {})" },
    })
    init(home, ("{ src = %q, when = 'startup', build = function() vim.cmd('PtBuilt') end }"):format(repo))

    local restored = nvim(home, "+lua require('pantry.packtools').json('restore')", "+qa")

    t.eq({ 0, '[{"build":"done","plugin":"fbuilt"}]\n' }, { restored.code, restored.stdout })
  end)

  t.it("finishes a shell build before a headless first install quits", function()
    local repo = repos.repository(home, "sbuilt", { ["plugin/sbuilt.lua"] = { "vim.g.sbuilt = true" } })
    init(home, ("{ src = %q, build = 'sleep 1; echo built > built.txt' }"):format(repo))

    local installed = nvim(home, "+qa")

    t.eq({ 0, { "built" } }, {
      installed.code,
      vim.fn.readfile(home .. "/data/nvim/site/pack/core/opt/sbuilt/built.txt"),
    })
  end)

  t.it("reads a late plugin's ftdetect once in a headless start", function()
    local repo = repos.repository(home, "detected", {
      ["ftdetect/detected.lua"] = { "vim.g.detected = (vim.g.detected or 0) + 1" },
    })
    init(home, ("{ src = %q }"):format(repo))
    nvim(home, "+qa")

    local started = nvim(home, "+lua io.stdout:write(vim.g.detected)", "+qa")

    t.eq("1", started.stdout)
  end)
end)
