local t = require("test.testutil")
local save = require("pantry.ansible.vault.core.save")
local eq = t.eq

local OWN = { own_file = true, read_file = true, same_text = true, same_stamp = true, bang = false }

local with = function(changes)
  return save.decide(vim.tbl_extend("force", OWN, changes))
end

t.describe("ansible vault save", function()
  t.it("a save of unchanged text over the file as it was read writes nothing", function()
    eq("skip", with({}))
  end)

  t.it("changed text is sealed", function()
    eq("seal", with({ same_text = false }))
  end)

  t.it("unchanged text over a file that changed on disk is not skipped", function()
    eq({ "changed", "seal" }, { with({ same_stamp = false }), with({ same_stamp = false, bang = true }) })
  end)

  t.it("a file that changed on disk is kept until the save has a bang", function()
    eq({ "changed", "seal" }, {
      with({ same_text = false, same_stamp = false }),
      with({ same_text = false, same_stamp = false, bang = true }),
    })
  end)

  t.it("a write to another file, or to a new name after :saveas, is always sealed", function()
    eq({ "seal", "seal" }, {
      with({ own_file = false, same_stamp = false }),
      with({ read_file = false, same_stamp = false }),
    })
  end)
end)
