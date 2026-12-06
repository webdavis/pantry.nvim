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

  t.it("keeps a deep-copied leaf valid in its catalog", function()
    local sut = make_sut()
    local leaf = sut.types.ansible.playbook

    local copy = vim.deepcopy({ type = leaf }).type

    eq(true, leaf == copy)
    eq("ansible.playbook", sut:name(copy))
  end)

  t.it("renders a leaf as its dotted name", function()
    local sut = make_sut()

    local text = tostring(sut.types.ansible.playbook)

    eq("ansible.playbook", text)
  end)

  t.it("compares distinct leaves as unequal", function()
    local sut = make_sut()

    local same = sut.types.ansible.playbook == sut.types.ansible.tasks

    eq(false, same)
  end)

  t.it("does not expose internal fields through pairs", function()
    local sut = make_sut()
    local keys = {}

    for key in pairs(sut.types.yaml) do
      keys[#keys + 1] = key
    end

    eq({}, keys)
  end)

  t.it("keeps inspected output stable when a leaf is copied", function()
    local sut = make_sut()
    local leaf = sut.types.yaml

    local copied_output = vim.inspect(vim.deepcopy(leaf))

    eq(vim.inspect(leaf), copied_output)
  end)

  t.it("lists a namespace's names when it is used as a leaf", function()
    local sut = make_sut()

    local name, message = sut:name(sut.types.ansible)

    eq(nil, name)
    eq("ansible: choose galaxy, handlers, inventory, meta, playbook, requirements, rulebook, tasks, vars", message)
  end)

  t.it("rejects values not issued by the catalog", function()
    local sut = make_sut()
    local foreign = make_sut()

    for _, value in ipairs({ "ansible.playbook", foreign.types.ansible.playbook, {}, false }) do
      local name, message = sut:name(value)

      eq(nil, name)
      eq(
        "expected a yamlect type; choose ansible, cloudformation, docker-compose, github, gitlab, helm, kubernetes, openapi, yaml",
        message
      )
    end
  end)

  t.it("lists the local choices for a misspelled Lua field", function()
    local sut = make_sut()

    local ok, message = pcall(function()
      return sut.types.ansible.playbok
    end)

    eq(false, ok)
    local choices = "ansible: choose galaxy, handlers, inventory, meta, playbook, requirements, rulebook, tasks, vars"
    eq(true, message:find(choices, 1, true) ~= nil)
  end)

  t.it("lists the alternatives when a Lua field descends through a leaf", function()
    local sut = make_sut()

    local ok, message = pcall(function()
      return sut.types.yaml.extra
    end)

    eq(false, ok)
    local choices =
      "yaml is a type; choose ansible, cloudformation, docker-compose, github, gitlab, helm, kubernetes, openapi, yaml"
    eq(true, message:find(choices, 1, true) ~= nil)
  end)

  t.it("finds exact dotted or hyphenated leaf names", function()
    local sut = make_sut()

    for _, text in ipairs({ "ansible.playbook", "docker-compose", "yaml" }) do
      local name, message = sut:find(text)

      eq({ text }, { name, message })
    end
  end)

  t.it("rejects malformed paths before they can name a leaf", function()
    local sut = make_sut()
    local choices = "ansible: choose galaxy, handlers, inventory, meta, playbook, requirements, rulebook, tasks, vars"

    for _, text in ipairs({ "ansible..playbook", "ansible.playbook()", "ansible.playbook " }) do
      local name, message = sut:find(text)

      eq({ text, nil, true }, { text, name, message:find(choices, 1, true) ~= nil })
    end
  end)

  t.it("requires names without leading whitespace or an empty first or last segment", function()
    local sut = make_sut()

    for _, text in ipairs({ " ansible.playbook", ".ansible.playbook", "ansible.playbook." }) do
      local name, message = sut:find(text)

      eq(nil, name, text)
      eq(true, message:find("choose", 1, true) ~= nil)
    end
  end)

  t.it("does not treat a textual namespace as a type", function()
    local sut = make_sut()

    local name, message = sut:find("ansible")

    eq(nil, name)
    eq("ansible: choose galaxy, handlers, inventory, meta, playbook, requirements, rulebook, tasks, vars", message)
  end)

  t.it("lists the known leaf names for an unknown textual field", function()
    local sut = make_sut()

    local name, message = sut:find("helm.valus")

    eq(nil, name)
    eq(true, message:find("helm: choose chart, template, values", 1, true) ~= nil)
  end)
end)
