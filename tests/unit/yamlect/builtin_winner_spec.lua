local t = require("test.testutil")
local detect = require("pantry.yamlect.builtin").detect

t.describe("yamlect built-in rule provenance", function()
  t.it("identifies the rule that deliberately leaves a GitHub file plain", function()
    local file = { path = ".github/labels.yml", lines = { "- hosts: all" } }

    local name, rule = detect(file)

    t.eq({ "yaml", "path: .github/**" }, { name, rule })
  end)
end)
