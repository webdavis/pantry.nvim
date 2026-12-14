local t = require("test.testutil")
local builtin = require("pantry.yamlect.builtin")
local catalog = require("pantry.yamlect.catalog")
local comment = require("pantry.yamlect.comment")
local rules = require("pantry.yamlect.rules")

local function make_sut()
  local types = assert(catalog.new())
  local decide = require("pantry.yamlect.decision").new({
    catalog = types,
    read_comment = comment.read,
    match_rules = rules.match,
    detect_builtin = builtin.detect,
  })
  local function compile(make_rules)
    return rules.compile(make_rules(types.types), function(value)
      return types:name(value)
    end)
  end
  return decide, compile
end

t.describe("yamlect decision", function()
  t.it("stops at the first source that names a type, including explicit yaml", function()
    local decide, compile = make_sut()
    local sources = {
      override = "helm.values",
      project = compile(function(is)
        return { { type = is.yaml } }
      end),
      user = compile(function(is)
        return { { type = is.gitlab } }
      end),
    }
    local file = { path = "compose.yml", root = "/project", lines = { "# yamlect: kubernetes", "- hosts: all" } }
    local function winner()
      local decision = decide(file, sources)
      return { decision.type, decision.source, decision.rule }
    end

    t.eq({ "helm.values", "override", nil }, winner())
    sources.override = nil
    t.eq({ "kubernetes", "comment", nil }, winner())
    file.lines = { "- hosts: all" }
    t.eq({ "yaml", "project", 1 }, winner())
    sources.project = nil
    t.eq({ "gitlab", "user", 1 }, winner())
    sources.user = nil
    t.eq({ "docker-compose", "builtin", "path: **/{compose,docker-compose}{,.?*}" }, winner())
    file.path = "deploy.yml"
    t.eq({ "ansible.playbook", "builtin", "content: ansible.playbook" }, winner())
    file.lines = { "key: value" }
    t.eq({ "yaml", "default", nil }, winner())
  end)

  t.it("keeps problems from earlier sources and earlier rules of the winning source", function()
    local decide, compile = make_sut()
    local project = compile(function()
      return { {
        type = function()
          error("project failed", 0)
        end,
      } }
    end)
    local user = compile(function(is)
      return { {
        type = function()
          error("user failed", 0)
        end,
      }, { type = is.gitlab } }
    end)
    local file = { path = "deploy.yml", root = "/project", lines = { "# yamlect: ansible" } }

    local decision = decide(file, { project = project, user = user })

    t.eq({ "gitlab", 2 }, { decision.type, decision.rule })
    local comment_problem, project_problem, user_problem = unpack(decision.problems)
    t.eq({ "comment", 1 }, { comment_problem.source, comment_problem.lnum })
    t.matches("playbook", comment_problem.message)
    t.eq({ source = "project", index = 1, field = "type", message = "project failed" }, project_problem)
    t.eq({ source = "user", index = 1, field = "type", message = "user failed" }, user_problem)
  end)

  t.it("uses built-in path rules only for a lookup without buffer lines", function()
    local decide, compile = make_sut()
    local user = compile(function(is)
      return { { type = is.gitlab } }
    end)
    local file = { path = "compose.yml", root = "/project" }

    local decision = decide(file, { user = user })

    t.eq("docker-compose", decision.type)
  end)

  t.it("uses file-name and content rules when there is no project root", function()
    local decide, compile = make_sut()
    local user = compile(function(is)
      return { { glob = "*.yml", type = is.gitlab } }
    end)
    local file = { path = "deploy.yml", lines = { "- hosts: all" } }

    local decision = decide(file, { user = user })

    t.eq("ansible.playbook", decision.type)
  end)

  t.it("names a file of any name that a rule's glob matches", function()
    local decide, compile = make_sut()
    local user = compile(function(is)
      return { { glob = "inventory/*", type = is.ansible.inventory, any_name = true } }
    end)
    local file = { path = "inventory/production", root = "/project", lines = { "[web]" } }

    local decision = decide(file, { user = user })

    t.eq({ "ansible.inventory", "yaml.ansible", "user", 1 }, {
      decision.type,
      decision.filetype,
      decision.source,
      decision.rule,
    })
  end)

  t.it("leaves a file that is not YAML alone unless a rule names it", function()
    local decide, compile = make_sut()
    local user = compile(function(is)
      return { { glob = "inventory/*", type = is.ansible.inventory, any_name = true } }
    end)
    local file = { path = "init.lua", root = "/project", lines = { "# yamlect: kubernetes" } }

    local decision = decide(file, { user = user, override = "gitlab" })

    t.eq(nil, decision)
  end)
end)
