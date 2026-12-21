local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ plugins = { { src = %q, when = "startup" } } })
]]

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

t.describe("packtools reports from the command line", function()
  local home

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("gives the plugin folder's bytes on disk and the total", function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["plugin/first.lua"] = { string.rep("x", 999) } })
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), repo), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")

    local rows = vim.json.decode(nvim(home, "require('pantry.packtools').json('size')").stdout)

    t.eq(
      { "first", true, "total", rows[1].bytes },
      { rows[1].plugin, rows[1].bytes > 1000, rows[2].plugin, rows[2].bytes }
    )
  end)

  t.it("lists a plugin no earlier Neovim loaded as unused, and not one that loaded", function()
    home = repos.home()
    local first = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    local later = repos.repository(home, "later", { ["plugin/later.lua"] = { "" } })
    local lines = {
      ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
      ("require('pantry.packtools').setup({ plugins = { { src = %q, when = 'startup' },"):format(first),
      ("{ src = %q, when = { event = 'User', pattern = 'Never' } } } })"):format(later),
    }
    vim.fn.writefile(lines, home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
    nvim(home, "")

    local unused = vim.json.decode(nvim(home, "require('pantry.packtools').json('unused')").stdout)
    local kept = vim.json.decode(table.concat(vim.fn.readfile(home .. "/state/nvim/packtools/last_loaded.json"), "\n"))

    t.eq({ { { plugin = "later" } }, "number", nil }, { unused, type(kept.first), kept.later })
  end)

  t.it("checks the plugin list against the setup files in the folder the config names", function()
    home = repos.home()
    local setup = home .. "/config/nvim/lua/setup"
    vim.fn.mkdir(setup, "p")
    vim.fn.writefile({ "return {}" }, setup .. "/gone.lua")
    local lines = {
      ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
      ("require('pantry.packtools').setup({ setup_dir = %q, plugins = { { dir = %q } } })"):format(setup, home),
    }
    vim.fn.writefile(lines, home .. "/init.lua")

    local checked = nvim(home, "require('pantry.packtools').json('config_check')")

    t.eq({
      { plugin = vim.fs.basename(home), message = "has no setup hook or setup file", info = true },
      { plugin = "gone", message = "has a setup file but is not in the plugin list" },
    }, vim.json.decode(checked.stdout))
  end)
end)
