local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local eq = t.eq

local make_sut = function(extra)
  return assert(catalog.new(extra))
end

t.describe("yamlect catalog", function()
  t.it("publishes the built-in filetypes", function()
    local sut = make_sut()
    local expected = {
      ["ansible.galaxy"] = "yaml.ansible",
      ["ansible.handlers"] = "yaml.ansible",
      ["ansible.inventory"] = "yaml.ansible",
      ["ansible.meta"] = "yaml.ansible",
      ["ansible.playbook"] = "yaml.ansible",
      ["ansible.requirements"] = "yaml.ansible",
      ["ansible.rulebook"] = "yaml.ansible",
      ["ansible.tasks"] = "yaml.ansible",
      ["ansible.vars"] = "yaml.ansible",
      cloudformation = "yaml",
      ["docker-compose"] = "yaml.docker-compose",
      ["github.action"] = "yaml",
      ["github.dependabot"] = "yaml",
      ["github.workflow"] = "yaml",
      gitlab = "yaml.gitlab",
      ["helm.chart"] = "yaml",
      ["helm.template"] = "helm",
      ["helm.values"] = "yaml.helm-values",
      kubernetes = "yaml",
      openapi = "yaml",
      yaml = "yaml",
    }

    for name, filetype in pairs(expected) do
      eq({ name, filetype }, { name, sut:filetype(name) })
    end
  end)
end)
