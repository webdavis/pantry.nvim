local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.list")
end

t.describe("packtools list cmds", function()
  t.it("keeps a command with the first entry that lists it, and names both plugins", function()
    local list = make_sut()

    local entries, problems = list.check({
      { src = "a/owner.nvim", cmds = { "PtG" } },
      { src = "a/other.nvim", cmds = { "PtG", "PtH" } },
    })

    t.eq({ { "PtG" }, { "PtH" } }, { entries[1].cmds, entries[2].cmds })
    t.eq({
      { plugin = "other.nvim", field = "cmds", message = "command PtG is already taken by owner.nvim" },
    }, problems)
  end)
end)
