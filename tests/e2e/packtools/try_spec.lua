local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ check_updates = false, plugins = { %s } })
]]

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

local tried = "io.stdout:write(vim.json.encode({ require('pantry.packtools').actions().try(%q), vim.g.tried }))"

t.describe("packtools try for one Neovim", function()
  local home, repo, folder

  t.before_each(function()
    home = repos.home()
    repo = repos.repository(home, "first", { ["plugin/first.lua"] = { "vim.g.tried = true" } })
    folder = home .. "/data/nvim/packtools/try/first"
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), ""), "\n"), home .. "/init.lua")
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("loads a tried plugin at once, leaves the lock file alone and removes it at the next start", function()
    local out = vim.json.decode(nvim(home, tried:format(repo)).stdout)
    local before = vim.fn.isdirectory(folder)
    nvim(home, "")

    t.eq({ "first", true, 1, 0, 0 }, {
      out[1][1].plugin,
      out[2],
      before,
      vim.fn.filereadable(home .. "/config/nvim/nvim-pack-lock.json"),
      vim.fn.isdirectory(folder),
    })
  end)

  t.it("keeps a tried plugin loading at each start until the list has it, then removes its copy", function()
    local both = "require('pantry.packtools').actions().try(%q) require('pantry.packtools').json('keep', 'first')"
    local kept = nvim(home, both:format(repo))
    local next_start = nvim(home, "io.stdout:write(tostring(vim.g.tried))")
    local listed = ("{ src = %q, when = 'startup' }"):format(repo)
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), listed), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")

    t.eq({ { { plugin = "first", entry = ("{ src = %q }"):format(repo) } }, "true", 0, "[]" }, {
      vim.json.decode(kept.stdout),
      next_start.stdout,
      vim.fn.isdirectory(folder),
      table.concat(vim.fn.readfile(home .. "/state/nvim/packtools/tried.json"), ""),
    })
  end)

  t.it("prints a clean run that installs the plugin under its own temp folder and nowhere else", function()
    local row =
      vim.json.decode(nvim(home, ("require('pantry.packtools').json('try_clean', %q)"):format(repo)).stdout)[1]
    local tmp = row.command:match("'XDG_DATA_HOME=([^']+)/data'")

    local ran = vim.system({ "sh", "-c", row.command .. " --headless +qa" }, { env = repos.env }):wait()

    t.eq({ 0, 1, 0 }, {
      ran.code,
      vim.fn.isdirectory(tmp .. "/data/nvim/site/pack/core/opt/first"),
      vim.fn.isdirectory(home .. "/data/nvim/site/pack/core/opt/first"),
    })
    vim.fn.delete(tmp, "rf")
  end)
end)
