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
  t.it("returns untrusted when the store is missing", function()
    local store = make_sut()

    local status = store.status(path, "return {}")

    eq("untrusted", status)
  end)

  t.it("persists the SHA-256 for the exact approved bytes at the real path", function()
    local store, files = make_sut()
    local text = "abc"

    local ok = store.trust(path, text)
    local reopened = trust.new(files)

    eq(true, ok)
    eq({ [path] = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" }, vim.json.decode(files.read()))
    eq("trusted", reopened.status(path, text))
  end)

  t.it("does not trust changed file bytes", function()
    local store = make_sut()
    assert(store.trust(path, "return {}\n"))

    local status = store.status(path, "return {}\r\n")

    eq("untrusted", status)
  end)

  t.it("does not trust changes past a NUL byte", function()
    local store = make_sut()
    assert(store.trust(path, "a\0b"))

    local status = store.status(path, "a\0c")

    eq("untrusted", status)
  end)

  t.it("does not transfer trust to another path with the same text", function()
    local store = make_sut()
    assert(store.trust(path, "return {}"))

    local status = store.status("/other/.yamlect.lua", "return {}")

    eq("untrusted", status)
  end)
end)
