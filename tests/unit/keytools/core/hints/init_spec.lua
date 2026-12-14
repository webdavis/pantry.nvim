local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.hints")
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

  t.it("prefers a file-local mapping, then the one with the fewest keys", function()
    local hints = make_sut()
    local long = mapping({ "<Space>", "g", "m" }, "<Cmd>Git merge<CR>")
    local short = mapping({ "g", "m" }, "<Cmd>Git merge<CR>")
    local here = mapping({ "<Space>", "m", "m" }, "<Cmd>Git merge<CR>", { buffer = 3 })

    local without = hints.find("Git merge", { long, short })
    local with = hints.find("Git merge", { long, short, here })

    t.eq({ "gm", "<Space>mm" }, { without.keys, with.keys })
  end)

  t.it("names no mapping when none runs the command", function()
    local hints = make_sut()

    local hint = hints.find("Git merge", { mapping({ "g", "m" }, "<Cmd>Git merge --abort<CR>") })

    t.eq(nil, hint)
  end)
end)
