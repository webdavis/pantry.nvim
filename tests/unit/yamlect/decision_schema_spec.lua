local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")

local function make_sut(types)
  return require("pantry.yamlect.decision").new({
    catalog = assert(catalog.new(types)),
    read_comment = require("pantry.yamlect.comment").read,
    match_rules = require("pantry.yamlect.rules").match,
    detect_builtin = require("pantry.yamlect.builtin").detect,
  })
end

t.describe("yamlect decision schemas", function()
  t.it("selects Swagger 2 for a Swagger document named openapi.yaml", function()
    local decide = make_sut()

    local result = decide({ path = "openapi.yaml", lines = { 'swagger: "2.0" # legacy' } }, {})

    t.eq({ "openapi", "https://spec.openapis.org/oas/2.0/schema/2017-08-27" }, { result.type, result.schema })
  end)

  t.it("selects OpenAPI 3 for an OpenAPI 3 document named by its content", function()
    local decide = make_sut()

    local result = decide({ path = "api.yaml", lines = { "openapi: 3.1.0" } }, {})

    t.eq({ "openapi", "https://www.schemastore.org/openapi-3.X.json" }, { result.type, result.schema })
  end)

  t.it("keeps a Swagger document's configured schema override", function()
    local schema = "https://example.com/other.schema.json"
    local decide = make_sut({ openapi = { schema = schema } })

    local result = decide({ path = "api.yaml", lines = { "swagger: '2.0'" } }, {})

    t.eq({ "openapi", schema }, { result.type, result.schema })
  end)

  t.it("does not restore a disabled built-in schema for a Swagger document", function()
    local decide = make_sut({ openapi = { schema = false } })

    local result = decide({ path = "api.yaml", lines = { "swagger: '2.0'" } }, {})

    t.eq({ "openapi" }, { result.type, result.schema })
  end)
end)
