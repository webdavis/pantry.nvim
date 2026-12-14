local t = require("test.testutil")
local builtin_keys = require("pantry.keytools.builtin_keys")

local make_sut = function()
  return require("pantry.keytools.adapters.index")
end

local find = function(records, mode, keys)
  for _, record in ipairs(records) do
    if record.mode == mode and table.concat(record.keys) == keys then
      return record
    end
  end
end

t.describe("keytools index adapter", function()
  t.it("reads the running Neovim's key index, which holds gg and the iw text object", function()
    local index = make_sut()

    local records = builtin_keys.read(index.lines())

    t.matches("%S", find(records, "n", "gg").desc)
    t.matches("%S", find(records, "o", "iw").desc)
    t.matches("%S", find(records, "x", "iw").desc)
  end)
end)
