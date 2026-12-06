local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local eq = t.eq

local make_sut = function()
  return assert(catalog.new()).types
end

t.describe("yamlect read-only types", function()
  t.it("rejects field writes to a namespace", function()
    local is = make_sut()

    local ok = pcall(function()
      is.ansible.playbook = is.ansible.tasks
    end)

    eq(false, ok)
  end)

  t.it("rejects field writes to a leaf", function()
    local leaf = make_sut().yaml

    local ok = pcall(function()
      leaf.extra = true
    end)

    eq(false, ok)
  end)

  t.it("rejects metatable replacement on a live leaf", function()
    local leaf = make_sut().yaml

    local ok = pcall(setmetatable, leaf, nil)

    eq(false, ok)
  end)
end)
