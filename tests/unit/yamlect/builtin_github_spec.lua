local t = require("test.testutil")

local cases = {
  { "names a GitHub workflow without buffer content", ".github/workflows/ci.yml", {}, "github.workflow" },
  { "names a Gitea workflow", ".gitea/workflows/ci.yaml", {}, "github.workflow" },
  { "names a Forgejo workflow", ".forgejo/workflows/ci.yml", {}, "github.workflow" },
  { "names Dependabot configuration", ".github/dependabot.yaml", {}, "github.dependabot" },
  { "names an action with a top-level runs key", "tools/actions/setup/action.yaml", { "runs:" }, "github.action" },
  { "does not name an action without a buffer", "action.yml", {} },
  { "does not mistake an Ansible task for an action", "tasks/action.yml", { "- name: Configure the host" } },
  { "does not accept an indented runs key", "action.yml", { "config:", "  runs:" } },
  { "keeps other GitHub files plain YAML", ".github/ISSUE_TEMPLATE/bug.yml", { "openapi: 3.1.0" }, "yaml" },
  { "keeps nested files out of workflow detection", ".github/workflows/samples/test.yaml", {}, "yaml" },
  { "uses the workflow path before the action name", ".github/workflows/action.yml", { "runs:" }, "github.workflow" },
  { "ignores extensions other than yml and yaml", ".github/workflows/ci.json", {} },
}

t.describe("yamlect built-in GitHub rules", function()
  for _, case in ipairs(cases) do
    local name, path, lines, expected = unpack(case)
    t.it(name, function()
      local detect = require("pantry.yamlect.builtin").detect
      local file = { path = path, lines = lines, ansible_project = false }

      local detected = detect(file)

      t.eq(expected, detected)
    end)
  end
end)
