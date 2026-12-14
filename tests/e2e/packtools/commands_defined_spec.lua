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
end)
