local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ check_updates = false, plugins = { { src = %q, when = "startup" } } })
]]

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

local said = "io.stdout:write(vim.json.encode({ vim.g.from, require('pantry.packtools').actions().health() }))"

t.describe("packtools local copy across restarts", function()
  local home, copy

  t.before_each(function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["plugin/first.lua"] = { "vim.g.from = 'vim.pack'" } })
    copy = home .. "/code/first"
    vim.fn.mkdir(copy .. "/plugin", "p")
    vim.fn.writefile({ "vim.g.from = 'local'" }, copy .. "/plugin/first.lua")
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), repo), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("loads the plugin from the local folder after use_local and from vim.pack after use_remote", function()
    nvim(home, ("require('pantry.packtools').json('use_local', 'first', %q)"):format(copy))
    local switched = vim.json.decode(nvim(home, said).stdout)
    nvim(home, "require('pantry.packtools').json('use_remote', 'first')")
    local back = vim.json.decode(nvim(home, said).stdout)

    t.eq({ "local", copy, "vim.pack" }, { switched[1], switched[2][1]["local"], back[1] })
  end)

  t.it("loads from vim.pack and says why when the local folder is gone", function()
    nvim(home, ("require('pantry.packtools').json('use_local', 'first', %q)"):format(copy))
    vim.fn.delete(copy, "rf")

    local gone = vim.json.decode(nvim(home, said).stdout)

    t.eq({ "vim.pack", copy .. " does not exist, so the installed copy loads" }, { gone[1], gone[2][1].message })
  end)
end)
