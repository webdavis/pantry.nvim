local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect schemas in yaml-language-server", function()
  Helpers.new_child([[vim.cmd.filetype("on"); require("pantry.yamlect").setup()]])

  t.it("sends a Kubernetes binding using the file URI", function()
    local root_uri, maps = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment(*+) é.yaml", { "apiVersion: apps/v1", "kind: Deployment", "metadata: {}" })
      local server = fake.new("yamlls")

      server.attach(buf)

      return { vim.uri_from_bufnr(buf):match("^(.+)/[^/]+$"), server.maps }
    end))

    local map = assert(vim.json.decode(maps[1]))
    map.kubernetes[1] = map.kubernetes[1]:gsub("%%%x%x", string.upper)
    t.eq({ kubernetes = { root_uri .. [[/deployment\(\*\+\)%20%C3%A9.yaml]] } }, map)
    t.eq(1, #maps)
  end)

  for _, case in ipairs({
    { "plain YAML", "yamlls", "plain.yaml", { "key: value" } },
    { "files not named by yamlect", "yamlls", "deployment.txt", { "# yamlect: kubernetes" } },
    { "other servers", "other_yaml", "deployment.yaml", { "# yamlect: kubernetes" } },
  }) do
    t.it("sends no schema association for " .. case[1], function()
      local maps = n.exec_lua(function(input)
        local fake = require("tests.e2e.yamlect.schema_server")
        local open = fake.workspace()
        local buf = open(input[3], input[4])
        local server = fake.new(input[2])

        server.attach(buf)

        return server.maps
      end, case)

      t.eq({}, maps)
    end)
  end

  for _, case in ipairs({
    { "openapi.yaml", { 'swagger: "2.0"' }, "https://spec.openapis.org/oas/2.0/schema/2017-08-27" },
    {
      "service.sam.yaml",
      { "Transform: AWS::Serverless-2016-10-31", "Resources:", "  Function:", "    Type: AWS::Serverless::Function" },
      "https://raw.githubusercontent.com/aws/serverless-application-model/main/samtranslator/schema/schema.json",
    },
  }) do
    t.it("sends the matching schema for " .. case[1], function()
      local binding, maps = unpack(n.exec_lua(function(input)
        local fake = require("tests.e2e.yamlect.schema_server")
        local open = fake.workspace()
        local buf = open(input[1], input[2])
        local server = fake.new("yamlls")

        server.attach(buf)

        return { server.binding(buf, input[3]), server.maps }
      end, case))

      t.eq({ binding }, maps)
    end)
  end

  t.it("leaves configured server schema matches in place", function()
    local before, after, count = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment.yaml", { "# yamlect: kubernetes" })
      local settings = { yaml = { schemas = { ["https://example.com/user.schema.json"] = { "deployment.yaml" } } } }
      local before = vim.deepcopy(settings)
      local server = fake.new("yamlls", { settings = settings })

      local client = server.attach(buf)

      return { before, client.settings, #server.maps }
    end))

    t.eq(before, after)
    t.eq(1, count)
  end)
end)
