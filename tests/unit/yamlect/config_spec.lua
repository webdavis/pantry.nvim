local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local rules = require("pantry.yamlect.rules")

local function make_sut(uv)
  return require("pantry.yamlect.config").new({
    new_catalog = catalog.new,
    compile_rules = rules.compile,
    fs = vim.fs,
    uv = uv or vim.uv,
  })
end

t.describe("yamlect configuration", function()
  t.it("grants folder trust through a configured alias", function()
    local configure = make_sut({
      fs_realpath = function(path)
        return path == "/alias" and "/real"
      end,
      fs_stat = function(path)
        return path == "/real" and { type = "directory" }
      end,
    })

    local cfg = configure({ trusted_folders = { "/alias" } })

    local store = require("pantry.yamlect.trust").new({
      trusted_folders = cfg.trusted_folders,
      read = function()
        return ""
      end,
    })

    t.eq("trusted", store.status("/real/nested/.yamlect.lua", "return {}"))
  end)

  t.it("skips missing trusted folders and records them for health", function()
    local configure = make_sut({
      fs_realpath = function()
        return nil, "missing", "ENOENT"
      end,
    })

    local cfg = configure({ trusted_folders = { "/missing" } })

    t.eq({}, cfg.trusted_folders)
    t.eq({ "/missing" }, cfg.missing_trusted_folders)
  end)

  t.it("registers custom types before compiling the rules factory's list", function()
    local configure = make_sut()
    local opts = {
      types = { ["acme.bundle"] = { filetype = "yaml.bundle" } },
      rules = function(is)
        return { { glob = "ops/*.yml", type = is.acme.bundle } }
      end,
    }

    local cfg = configure(opts)
    local name = rules.match(cfg.rules, { path = "ops/config.yml" })

    t.eq({ "acme.bundle", "yaml.bundle" }, { name, cfg.catalog:filetype(name) })
  end)

  t.it("keeps the schema of a configured type in the catalog", function()
    local configure = make_sut()
    local schema = "https://example.com/bundle.schema.json"

    local cfg = configure({ types = { ["acme.bundle"] = { schema = schema } } })

    t.eq(schema, cfg.catalog:schema("acme.bundle"))
  end)

  t.it("rejects invalid schemas with the full option path", function()
    local configure = make_sut()

    for _, schema in ipairs({ true, {}, 42, "", " \t" }) do
      local ok, message = pcall(configure, { types = { ["acme.bundle"] = { schema = schema } } })

      t.eq(false, ok)
      t.eq(true, message:find('pantry.yamlect.types["acme.bundle"].schema: expected a non-blank', 1, true) ~= nil)
    end
  end)

  t.it("compiles a list with rules that return a type later", function()
    local configure = make_sut()
    local cfg = configure({
      rules = function(is)
        return {
          {
            glob = "ops/*.yml",
            type = function()
              return is.gitlab
            end,
          },
        }
      end,
    })

    local name = rules.match(cfg.rules, { path = "ops/config.yml" })

    t.eq("gitlab", name)
  end)

  local invalid = {
    { "pantry.yamlect:", false },
    { "pantry.yamlect.enabled:", { enabled = "yes" } },
    { "pantry.yamlect.rulez:", { rulez = {} } },
    { "pantry.yamlect[1]:", { [1] = "unknown" } },
    { "pantry.yamlect.types[1]:", { types = { [1] = {} } } },
    { 'pantry.yamlect.types["acme.bundle"][1]:', { types = { ["acme.bundle"] = { "yaml" } } } },
    { "pantry.yamlect.types:", { types = true } },
    { 'pantry.yamlect.types["acme.bundle"].filetype:', { types = { ["acme.bundle"] = { filetype = false } } } },
    { 'pantry.yamlect.types["acme.bundle"].ft:', { types = { ["acme.bundle"] = { ft = "yaml" } } } },
    { "pantry.yamlect.rules:", { rules = true } },
    { "pantry.yamlect.rules:", { rules = {} } },
    { "pantry.yamlect.trusted_folders:", { trusted_folders = { folder = "/repo" } } },
    { "pantry.yamlect.trusted_folders[1]:", { trusted_folders = { false } } },
    { "pantry.yamlect.trusted_folders[1]:", { trusted_folders = { "relative" } } },
    { "pantry.yamlect.trusted_folders[1]:", { trusted_folders = { "" } } },
    { "pantry.yamlect.trusted_folders[1]:", { trusted_folders = { "~someone/folder" } } },
    { "pantry.yamlect.rules:", {
      rules = function()
        return false
      end,
    } },
    {
      "pantry.yamlect.rules[1].type:",
      {
        rules = function()
          return { { type = "kubernetes" } }
        end,
      },
    },
    {
      "pantry.yamlect.rules[1].glob:",
      {
        rules = function()
          return { { glob = "/abs.yml" } }
        end,
      },
    },
    { "pantry.yamlect.rules:", {
      rules = function()
        error("factory failed")
      end,
    } },
  }
  for _, case in ipairs(invalid) do
    t.it("gives the full path " .. case[1] .. " on invalid configuration", function()
      local configure = make_sut()

      local ok, message = pcall(configure, case[2])

      t.eq(false, ok)
      t.eq(true, message:find(case[1], 1, true) ~= nil)
    end)
  end
end)
