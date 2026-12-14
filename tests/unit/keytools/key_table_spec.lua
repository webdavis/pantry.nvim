local t = require("test.testutil")

local make_sut = function(records)
  return require("pantry.keytools.key_table").new(records)
end

local record = function(mode, keys, fields)
  return vim.tbl_extend("force", { mode = mode, keys = keys, id = table.concat(keys) }, fields or {})
end

t.describe("keytools key table", function()
  t.it("lists the mappings that follow a prefix in one mode", function()
    local split = record("n", { "<Space>", "s" })
    local find = record("n", { "<Space>", "f" })
    local key_table = make_sut({ split, find, record("x", { "<Space>", "y" }), record("n", { "g", "x" }) })

    local next_keys = key_table.follow("n", { "<Space>" })

    t.eq({ { key = "f", mapping = find, longer = false }, { key = "s", mapping = split, longer = false } }, next_keys)
  end)

  t.it("marks a key that starts longer mappings", function()
    local key_table = make_sut({ record("n", { "<Space>", "g", "b" }), record("n", { "<Space>", "g", "s" }) })

    local next_keys = key_table.follow("n", { "<Space>" })

    t.eq({ { key = "g", longer = true } }, next_keys)
  end)

  t.it("marks a key that is both a mapping and the start of longer mappings", function()
    local paste = record("n", { "<Space>", "p" })
    local key_table = make_sut({ record("n", { "<Space>", "p", "p" }), paste })

    local next_keys = key_table.follow("n", { "<Space>" })

    t.eq({ { key = "p", mapping = paste, longer = true } }, next_keys)
  end)
end)
