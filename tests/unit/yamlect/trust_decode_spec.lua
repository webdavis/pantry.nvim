local t = require("test.testutil")
local trust = require("pantry.yamlect.trust")
local eq = t.eq

local path = "/project/.yamlect.lua"
local function make_sut(saved)
  local files = {
    read = function()
      return saved or ""
    end,
    write = function(text)
      saved = text
      return true
    end,
  }
  return trust.new(files), files
end

t.describe("yamlect content trust", function()
  for label, saved in pairs({
    ["invalid JSON"] = "[broken",
    ["a scalar"] = "true",
    ["an array"] = '["bad"]',
  }) do
    t.it("treats a store with " .. label .. " as empty", function()
      local store = make_sut(saved)

      local status = store.status(path, "return {}")

      eq("untrusted", status)
    end)
  end
end)
