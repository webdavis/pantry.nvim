local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.hints")
end

local mapping = function(keys, rhs, fields)
  return vim.tbl_extend("force", { mode = "n", keys = keys, id = rhs }, fields or {})
end

t.describe("keytools hints", function()
  t.it("names the mapping that runs exactly the typed command with <Cmd>", function()
    local hints = make_sut()
    local records = {
      mapping({ "<Space>", "g", "s" }, "<Cmd>Git status<CR>"),
      mapping({ "<Space>", "g", "m" }, "<Cmd>Git merge<CR>", { desc = "Merge" }),
    }

    local hint = hints.find("  Git merge ", records)

    t.eq({ mode = "n", keys = "<Space>gm", desc = "Merge" }, hint)
  end)

  t.it("names a mapping that types the command after a colon, keeping case", function()
    local hints = make_sut()
    local records = { mapping({ "g", "M" }, ":git merge<CR>"), mapping({ "g", "m" }, ":Git merge<cr>") }

    local hint = hints.find("Git merge", records)

    t.eq("gm", hint.keys)
  end)
end)
