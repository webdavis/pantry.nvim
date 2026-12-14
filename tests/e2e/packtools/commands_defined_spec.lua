local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local never = { event = "User", pattern = "PacktoolsNever" }

local plain = function(home, when, names)
  local lines = {}
  for _, name in ipairs(names) do
    lines[#lines + 1] = ("command %s let g:ran = '%s'"):format(name, name)
  end
  local repo = repos.repository(home, "plain", { ["plugin/plain.vim"] = lines })
  n.exec_lua([[require("pantry.packtools").setup({ plugins = ... })]], { { src = repo, when = when, cmds = names } })
end

t.describe("packtools listed commands a plugin defines without a bang", function()
  local home

  t.before_each(function()
    home = repos.home()
    repos.start(home)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("lets the plugin define its command when load() loads it", function()
    plain(home, never, { "Pa" })

    n.exec_lua("require('pantry.packtools').load('plain')")

    t.eq("let g:ran = 'Pa'", n.exec_lua("return vim.api.nvim_get_commands({}).Pa.definition"))
  end)

  t.it("lets the plugin define every listed command when the first use of one loads it", function()
    plain(home, never, { "Pa", "Pb" })

    n.command("Pa")

    t.eq("let g:ran = 'Pb'", n.exec_lua("return vim.api.nvim_get_commands({}).Pb.definition"))
  end)

  t.it("runs a listed command of a plugin that loaded during setup with no screen", function()
    plain(home, "late", { "Pa" })

    n.command("Pa")

    t.eq("Pa", n.exec_lua("return vim.g.ran"))
  end)

  t.it("lets a plugin loaded at setup define a command another plugin also lists, and shows the problem", function()
    local owner = repos.repository(home, "owner", { ["plugin/owner.vim"] = { "command PtG let g:ran = 'owner'" } })
    local other = repos.repository(home, "other", { ["plugin/other.vim"] = { "let g:other = 1" } })

    n.exec_lua([[require("pantry.packtools").setup({ plugins = ... })]], {
      { src = owner, when = "startup", cmds = { "PtG" } },
      { src = other, when = "used", cmds = { "PtG" } },
    })
    n.command("PtG")

    local seen = n.exec_lua([[
      local health = vim.tbl_map(function(problem)
        return { plugin = problem.plugin, field = problem.field, message = problem.message }
      end, require("pantry.packtools").actions().health())
      return { vim.g.ran, vim.v.errmsg:find("E174") ~= nil, health }
    ]])

    t.eq({
      "owner",
      false,
      { { plugin = "other", field = "cmds", message = "command PtG is already taken by owner" } },
    }, seen)
  end)
end)
