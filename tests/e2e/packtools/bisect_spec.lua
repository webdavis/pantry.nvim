local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local names = { "first", "second", "third" }

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

local step = function(home, name)
  return vim.json.decode(nvim(home, ("require('pantry.packtools').json(%q)"):format(name)).stdout)
end

local at = function(home)
  return vim.tbl_map(function(name)
    return repos.git(home .. "/data/nvim/site/pack/core/opt/" .. name, "rev-parse", "HEAD")
  end, names)
end

local updated = function(home)
  local entries, old, new = {}, {}, {}
  for index, name in ipairs(names) do
    local repo = repos.repository(home, name, { ["plugin/" .. name .. ".lua"] = { "" } })
    entries[#entries + 1] = ("{ src = %q, when = 'startup' }"):format(repo)
    old[index] = repos.git(repo, "rev-parse", "HEAD")
  end
  local config = "vim.opt.runtimepath:prepend(%q) require('pantry.packtools').setup({ plugins = { %s } })"
  vim.fn.writefile({ config:format(vim.fn.getcwd(), table.concat(entries, ", ")) }, home .. "/init.lua")
  nvim(home, "require('pantry.packtools').json('restore')")
  for index, name in ipairs(names) do
    repos.git(home .. "/repos/" .. name, "commit", "-q", "--allow-empty", "-m", "newer")
    new[index] = repos.git(home .. "/repos/" .. name, "rev-parse", "HEAD")
  end
  nvim(home, "require('pantry.packtools').actions().update()")
  return old, new
end

t.describe("packtools bisect through vim.pack", function()
  local home

  t.before_each(function()
    home = repos.home()
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("halves the last update over restarts until one plugin is left, then keeps only it held back", function()
    local old, new = updated(home)

    step(home, "bisect_start")
    local started = at(home)
    step(home, "bisect_good")
    local narrowed = at(home)
    local answer = step(home, "bisect_good")

    t.eq({
      { old[1], old[2], new[3] },
      { old[1], new[2], new[3] },
      {
        plugin = "first",
        from = old[1],
        to = new[1],
        message = "this update brought the problem; kept at its old revision",
      },
      { old[1], new[2], new[3] },
      {},
    }, {
      started,
      narrowed,
      answer[1],
      at(home),
      vim.json.decode(table.concat(vim.fn.readfile(home .. "/state/nvim/packtools/bisect.json"), "\n")),
    })
  end)

  t.it("returns every plugin to its updated revision when reset partway", function()
    local _, new = updated(home)
    step(home, "bisect_start")

    step(home, "bisect_reset")

    t.eq({ new, { { plugin = "all plugins", message = "no bisect is running; start one with bisect_start" } } }, {
      at(home),
      step(home, "bisect_good"),
    })
  end)
end)
