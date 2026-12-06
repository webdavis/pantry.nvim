local t = require("test.testutil")
local trust = require("pantry.yamlect.trust")
local eq = t.eq

local path = "/project/.yamlect.lua"
local function make_sut(saved)
  local files = {
    trusted_folders = { "/project" },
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
    ["an empty array"] = "[]",
  }) do
    t.it("blocks a trusted folder when the store contains " .. label, function()
      local store = make_sut(saved)

      local status, problem = store.status(path, "return {}")

      eq(nil, status)
      t.matches("expected a JSON object", problem)
    end)
  end
end)
