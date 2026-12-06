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
  t.it("treats a malformed hash as a deny for that path", function()
    local store = make_sut('{"/project/.yamlect.lua":"' .. string.rep("z", 64) .. '"}')

    local status = store.status(path, "return {}")

    eq("denied", status)
  end)

  t.it("keeps a valid deny next to a malformed entry", function()
    local store = make_sut('{"/project/.yamlect.lua":"deny","/elsewhere/.yamlect.lua":7}')

    local status = store.status(path, "return {}")

    eq("denied", status)
  end)

  t.it("persists an explicit deny regardless of future file contents", function()
    local store, files = make_sut()
    assert(store.trust(path, "return {}"))

    local ok = store.deny(path)
    local reopened = trust.new(files)

    eq(true, ok)
    eq("denied", reopened.status(path, "return { }"))
    eq("untrusted", reopened.status("/other/.yamlect.lua", "return { }"))
  end)

  t.it("allows a later explicit trust to replace a deny", function()
    local store = make_sut()
    assert(store.deny(path))

    local ok = store.trust(path, "return {}")

    eq(true, ok)
    eq("trusted", store.status(path, "return {}"))
  end)
end)
