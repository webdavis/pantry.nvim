local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

local fugitive = { src = "tpope/vim-fugitive", when = { event = "User", pattern = "Never" }, cmds = { "Git", "G" } }

t.describe("packtools loading on a command", function()
  t.it("waits for its commands to be used, then loads the plugin and records why", function()
    local loading, seen = make_sut()
    loading.start({ fugitive })
    local armed = vim.tbl_filter(function(step)
      return step[1] == "events.once"
    end, seen.steps)

    seen.armed[#seen.armed]({ event = "CmdUndefined", buf = 1 })

    t.eq({ { { "events.once", "Never" }, { "events.once", { "Git", "G" } } }, "command" }, {
      armed,
      loading.records.slowest()[1].why,
    })
  end)

  t.it("reads the files of a plugin loaded at startup when one of its commands is used", function()
    local loading, seen = make_sut()
    loading.start({ { src = "tpope/vim-fugitive", when = "startup", cmds = { "Git" } } })

    seen.armed[#seen.armed]({ event = "CmdUndefined", buf = 1 })

    t.eq({ "packadd", "vim-fugitive" }, seen.steps[#seen.steps])
  end)
end)
