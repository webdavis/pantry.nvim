local t = require("test.testutil")
local trust = require("pantry.yamlect.trust")
local eq = t.eq

local path = "/project/.yamlect.lua"
local function make_sut(saved, trusted_folders)
  local files = {
    trusted_folders = trusted_folders,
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

t.describe("yamlect folder trust", function()
  t.it("trusts rules at any depth below a folder with a trailing slash", function()
    local store = make_sut(nil, { "/mine/" })

    local status = store.status("/mine/project/deep/.yamlect.lua", "return {}")

    eq("trusted", status)
  end)

  t.it("does not trust a sibling with the same path prefix", function()
    local store = make_sut(nil, { "/mine" })

    local status = store.status("/mine2/.yamlect.lua", "return {}")

    eq("untrusted", status)
  end)

  t.it("does not grant folder trust to a rules symlink whose target has another name", function()
    local locate = require("pantry.yamlect.project_path").new({
      fs = vim.fs,
      realpath = function()
        return "/mine/tools/setup.lua"
      end,
    })
    local store = make_sut(nil, { "/mine" })

    local project = locate("/checkout/deploy.yml", "/checkout")

    eq("untrusted", store.status(project.path, "return {}"))
  end)

  t.it("trusts descendants of the filesystem root", function()
    local store = make_sut(nil, { "/" })

    local status = store.status(path, "return {}")

    eq("trusted", status)
  end)

  t.it("does not treat an empty folder option as the filesystem root", function()
    local store = make_sut(nil, { "" })

    local status = store.status(path, "return {}")

    eq("untrusted", status)
  end)

  t.it("ignores relative folder options even when they prefix the supplied path", function()
    local store = make_sut(nil, { "project", "~/project" })

    local status = store.status("project/.yamlect.lua", "return {}")

    eq("untrusted", status)
  end)

  t.it("gives an explicit deny precedence over a trusted folder", function()
    local store = make_sut(nil, { "/project" })
    assert(store.deny(path))

    local status = store.status(path, "return {}")

    eq("denied", status)
  end)
  t.it("does not trust a folder when the store cannot be read", function()
    local store = trust.new({
      trusted_folders = { "/project" },
      read = function()
        return nil, "cannot read trust store"
      end,
    })

    local status, problem = store.status(path, "return {}")

    eq(nil, status)
    eq("cannot read trust store", problem)
  end)

  t.it("keeps a deny in a trusted folder even with a malformed neighbor", function()
    local store = make_sut('{"/project/.yamlect.lua":"deny","/elsewhere/.yamlect.lua":7}', { "/project" })

    local status = store.status(path, "return {}")

    eq("denied", status)
  end)
end)
