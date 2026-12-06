local t = require("test.testutil")
local trust = require("pantry.yamlect.trust")
local eq = t.eq

local path = "/project/.yamlect.lua"
t.describe("yamlect trust store failures", function()
  t.it("returns a problem for an unreadable store", function()
    local store = trust.new({
      read = function()
        error("unreadable store", 0)
      end,
    })

    local status, problem = store.status(path, "return {}")

    eq(nil, status)
    eq("unreadable store", problem)
  end)

  t.it("does not replace an unreadable store", function()
    local stored = '{"/project/.yamlect.lua":"deny"}'
    local store = trust.new({
      read = function()
        return nil, "permission denied"
      end,
      write = function(text)
        stored = text
        return true
      end,
    })

    local ok, problem = store.trust(path, "return {}")

    eq(nil, ok)
    eq("permission denied", problem)
    eq('{"/project/.yamlect.lua":"deny"}', stored)
  end)

  t.it("reports a failed write without granting trust", function()
    local store = trust.new({
      read = function()
        return ""
      end,
      write = function()
        return nil, "permission denied"
      end,
    })

    local ok, problem = store.trust(path, "return {}")

    eq(nil, ok)
    eq("permission denied", problem)
    eq("untrusted", store.status(path, "return {}"))
  end)
end)
