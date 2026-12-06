local t = require("test.testutil")
local detect = require("pantry.yamlect.builtin").detect

local cases = {
  { "names a vault from its first line", "ansible.vars", { "$ANSIBLE_VAULT;1.1;AES256" } },
  { "does not find a vault after the first line", nil, { "", "$ANSIBLE_VAULT;1.1;AES256" } },
  { "does not name an empty file", nil, { "" } },
  { "applies path rules before the vault header", "docker-compose", { "$ANSIBLE_VAULT;1.1;AES256" }, "compose.yml" },
  { "names a CloudFormation version key", "cloudformation", { "AWSTemplateFormatVersion: '2010-09-09'" } },
  { "names an inline SAM transform", "cloudformation", { "Transform: 'AWS::Serverless-2016-10-31'" } },
  {
    "names a SAM transform in a flow list",
    "cloudformation",
    { "Transform: [AWS::LanguageExtensions, AWS::Serverless-2016-10-31]" },
  },
  {
    "names a SAM transform in a block list",
    "cloudformation",
    { "Transform:", "- AWS::LanguageExtensions", "- AWS::Serverless-2016-10-31" },
  },
  {
    "names a CloudFormation template without a version key",
    "cloudformation",
    { "Resources:", "  Bucket:", "    Type: AWS::S3::Bucket" },
  },
  {
    "recognizes a quoted custom resource",
    "cloudformation",
    { "Resources:", "  Hook:", '    Type: "Custom::Hook"' },
  },
  {
    "recognizes an Alexa resource",
    "cloudformation",
    { "Resources:", "  Skill:", "    Type: Alexa::ASK::Skill" },
  },
  { "does not name an ordinary Resources list", nil, { "Resources:", "  - steel" } },
  { "does not name a resource type outside Resources", nil, { "Resources: {}", "Other:", "  Type: AWS::S3::Bucket" } },
  { "does not read SAM transforms from comments", nil, { "Transform: AWS::Something # AWS::Serverless-2016-10-31" } },
  { "does not name a transform with a similar name", nil, { "Transform: AWS::ServerlessOther" } },
  { "does not mistake a SAM mention for a transform", nil, { [[Transform: "not AWS::Serverless-2016-10-31"]] } },
  {
    "does not mistake a SAM mention in a quoted flow-list entry for a transform",
    nil,
    { [=[Transform: ["prefix, AWS::Serverless-2016-10-31, suffix"]]=] },
  },
  {
    "does not read a quoted scalar as a SAM transform list",
    nil,
    { [[Transform: "[AWS::Serverless-2016-10-31]"]] },
  },
  {
    "reads a tagged SAM transform from the next indented line",
    "cloudformation",
    { "Transform:", [[  !!str 'AWS::Serverless-2016-10-31' # SAM]] },
  },
  { "names a document with an OpenAPI 3 version", "openapi", { "openapi: 3.1.0" } },
  { "names a document with a quoted Swagger 2 version", "openapi", { [[swagger: "2.0"]] } },
  { "reads an OpenAPI version from the next indented line", "openapi", { "openapi:", "  3.1.0" } },
  { "reads a tagged inline OpenAPI version", "openapi", { [[openapi: !!str '3.1.0' # version]] } },
  { "reads an indented Swagger version with CRLF endings", "openapi", { "swagger:\r", '  "2.0"\r' } },
  { "does not read an indented OpenAPI key", nil, { "examples:", "  openapi: 3.1.0" } },
  { "does not name an unsupported OpenAPI version", nil, { "openapi: 2.0" } },
  { "does not name an unsupported Swagger version", nil, { "swagger: 3.0" } },
  {
    "uses CloudFormation content before OpenAPI content",
    "cloudformation",
    { "openapi: 3.1.0", "AWSTemplateFormatVersion: '2010-09-09'" },
  },
}

t.describe("yamlect built-in content rules", function()
  for _, case in ipairs(cases) do
    local name, expected, lines, path = unpack(case, 1, 4)
    t.it(name, function()
      local file = { path = path or "sample.yml", lines = lines, ansible_project = false }

      local detected = detect(file)

      t.eq(expected, detected)
    end)
  end
end)
