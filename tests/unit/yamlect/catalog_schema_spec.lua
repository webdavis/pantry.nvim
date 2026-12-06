local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")

t.describe("yamlect catalog schemas", function()
  t.it("provides schemas only for Kubernetes, OpenAPI and CloudFormation by default", function()
    local types = assert(catalog.new())

    local schemas = {}
    for _, name in ipairs(types:names()) do
      schemas[name] = types:schema(name)
    end

    t.eq({
      kubernetes = "kubernetes",
      openapi = "https://www.schemastore.org/openapi-3.X.json",
      cloudformation = "https://raw.githubusercontent.com/aws/serverless-application-model/main/samtranslator/schema/schema.json",
    }, schemas)
  end)
end)
