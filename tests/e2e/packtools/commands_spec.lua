local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local never = { event = "User", pattern = "PacktoolsNever" }

local commanded = function(home, options)
  local repo = repos.repository(home, "commanded", {
    ["plugin/commanded.lua"] = {
      ("vim.api.nvim_create_user_command('Pt', function(args) vim.g.ran = args.args end, %s)"):format(options),
    },
  })
  n.exec_lua(
    [[require("pantry.packtools").setup({ plugins = ... })]],
    { { src = repo, when = never, cmds = { "Pt" } } }
  )
end

t.describe("packtools command line through a stand-in", function()
  local home

  t.before_each(function()
    home = repos.home()
    repos.start(home)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("runs the command after a bar when the plugin's command allows a bar", function()
    commanded(home, "{ nargs = '*', bar = true }")

    n.command("Pt a | let g:after = 1")

    t.eq({ "a", 1 }, n.exec_lua("return { vim.g.ran, vim.g.after }"))
  end)

  t.it("gives the bar and what follows to the plugin's command when it takes no bar", function()
    commanded(home, "{ nargs = '*' }")

    n.command("Pt a | b")

    t.eq("a | b", n.exec_lua("return vim.g.ran"))
  end)
end)
