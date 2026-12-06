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
