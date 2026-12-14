local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

local fugitive = { src = "tpope/vim-fugitive", when = { event = "User", pattern = "Never" }, cmds = { "Git", "G" } }

t.describe("packtools loading on a command", function()
  t.it("stands in for each of its commands, then loads the plugin when one is used and records why", function()
    local loading, seen = make_sut()
    loading.start({ fugitive })
    local added = vim.tbl_filter(function(step)
      return step[1] == "commands.add"
    end, seen.steps)

    seen.commands.G.load()

    t.eq({ { { "commands.add", "Git" }, { "commands.add", "G" } }, "command" }, {
      added,
      loading.records.slowest()[1].why,
    })
  end)

  t.it("names the plugin when it was loaded for a command it did not define", function()
    local loading, seen = make_sut()
    loading.start({ fugitive })

    seen.commands.Git.missing()

    t.eq(
      { "problem", { plugin = "vim-fugitive", field = "cmds", message = "did not define the command Git" } },
      seen.steps[#seen.steps]
    )
  end)

  t.it("removes its stand-in commands when it stops", function()
    local loading, seen = make_sut()
    loading.start({ fugitive })

    loading.stop()

    t.eq(
      { { "commands.remove", "Git" }, { "commands.remove", "G" } },
      vim.tbl_filter(function(step)
        return step[1] == "commands.remove"
      end, seen.steps)
    )
  end)

  t.it("leaves a listed command the user has already defined and reports it as a problem", function()
    local loading, seen = make_sut()
    seen.defined = { Git = true }

    loading.start({ fugitive })

    t.eq({
      { { "commands.add", "G" } },
      { plugin = "vim-fugitive", field = "cmds", message = "names Git, which is already defined" },
    }, {
      vim.tbl_filter(function(step)
        return step[1] == "commands.add"
      end, seen.steps),
      loading.problems()[#loading.problems()],
    })
  end)

  t.it("reads the files of a plugin loaded at startup when one of its commands is used", function()
    local loading, seen = make_sut()
    loading.start({ { src = "tpope/vim-fugitive", when = "startup", cmds = { "Git" } } })

    seen.armed[#seen.armed]({ event = "CmdUndefined", buf = 1 })

    t.eq({ "packadd", "vim-fugitive" }, seen.steps[#seen.steps])
  end)
end)
