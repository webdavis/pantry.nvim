local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.entry")
end

local checked = function(cmds)
  local normal, found = make_sut().check({ src = "tpope/vim-fugitive", cmds = cmds }, 1)
  return { normal.cmds, found }
end

t.describe("packtools entry commands", function()
  t.it("keeps the command names of an entry", function()
    t.eq({ { "Git", "G" }, {} }, checked({ "Git", "G" }))
  end)

  t.it("refuses command names that are not a list of text", function()
    local problem = { plugin = "vim-fugitive", field = "cmds", message = "must be a list of command names" }

    t.eq({ { nil, { problem } }, { nil, { problem } } }, { checked("Git"), checked({ "Git", 1 }) })
  end)
end)
