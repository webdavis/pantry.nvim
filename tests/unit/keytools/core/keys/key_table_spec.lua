local t = require("test.testutil")

local make_sut = function(records)
  return require("pantry.keytools.core.keys.key_table").new(records)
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

  t.it("lets a file-local mapping hide a global one with the same keys in its buffer only", function()
    local global = record("n", { "g", "d" }, { id = "global" })
    local here = record("n", { "g", "d" }, { id = "here", buffer = 3 })
    local key_table = make_sut({ global, here, record("n", { "g", "r" }, { buffer = 4 }) })

    local in_buffer = key_table.follow("n", { "g" }, 3)
    local elsewhere = key_table.follow("n", { "g" }, 5)

    t.eq({ { key = "d", mapping = here, longer = false } }, in_buffer)
    t.eq({ { key = "d", mapping = global, longer = false } }, elsewhere)
  end)
end)
