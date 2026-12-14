local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local hook = require("pantry.yamlect.hook")
local session = require("pantry.yamlect.session")

local function make_sut(decide)
  return session.new({
    api = {},
    new_ownership = function()
      return {}
    end,
    is_yaml = hook.is_yaml,
    catalog = assert(catalog.new()),
    changed = function() end,
    decide = decide,
  })
end

t.describe("yamlect session", function()
  t.it("leaves a file that is not YAML alone when detection fails", function()
    local sut = make_sut(function()
      error("broken", 0)
    end)

    local filetypes = { sut.detect("/project/init.lua"), sut.detect("/project/deploy.yml") }

    t.eq({ nil, "yaml" }, filetypes)
  end)
end)
