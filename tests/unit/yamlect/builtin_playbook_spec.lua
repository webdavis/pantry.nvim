local t = require("test.testutil")
local detect = require("pantry.yamlect.builtin").detect

local cases = {
  { "names a playbook with hosts on its first line", { "- hosts: localhost" }, "ansible.playbook" },
  {
    "names a playbook after comments, blanks and a document marker",
    { "# Before the document", " ", "--- # Start", "- name: Deploy", "  hosts: all" },
    "ansible.playbook",
  },
  { "names an imported playbook from its first item", { "- import_playbook: setup.yml" }, "ansible.playbook" },
  {
    "names a qualified playbook import",
    { "- name: Bring up the hosts", "  ansible.builtin.import_playbook: setup.yml" },
    "ansible.playbook",
  },
  { "names an item with hosts and rules as a rulebook", { "- rules: []", "  hosts: all" }, "ansible.rulebook" },
  { "does not name a rulebook without a play key", { "- rules: []" } },
  { "does not read hosts from the second item", { "- name: First", "- hosts: all" } },
  { "does not read hosts from a nested mapping", { "- vars:", "    hosts: all" } },
  {
    "does not read rules from a nested mapping",
    { "- vars:", "    rules: []", "  hosts: all" },
    "ansible.playbook",
  },
  { "does not read plays from inside a mapping", { "items:", "  - hosts: all" } },
  { "does not mistake a colon in a scalar for a key", { "- hosts:all" } },
  { "accepts extra space after the first list marker", { "-   name: First", "    hosts: all" }, "ansible.playbook" },
  { "reads a first item that starts with a comment", { "- # First play", "  hosts: all" }, "ansible.playbook" },
  { "reads later keys after a quoted first key", { '- "name": Deploy', "  hosts: localhost" }, "ansible.playbook" },
  { "accepts a quoted import key", { "- 'import_playbook': setup.yml" }, "ansible.playbook" },
  { "reads an anchored first item", { "- &deploy", "  hosts: all" }, "ansible.playbook" },
  { "reads an anchored flow mapping", { "- &deploy { hosts: all }" }, "ansible.playbook" },
  { "reads a one-line flow mapping", { '- {name: "Deploy", hosts: localhost}' }, "ansible.playbook" },
  { "reads a one-line flow rulebook", { '- {"hosts":"all", "rules":[]}' }, "ansible.rulebook" },
  { "ignores a nested hosts key in a flow mapping", { "- {vars: {hosts: all}}" } },
  { "ignores a hosts mention in a quoted flow value", { '- {name: "Deploy, hosts: all, today"}' } },
}

t.describe("yamlect built-in playbook content rules", function()
  for _, case in ipairs(cases) do
    local name, lines, expected = unpack(case)
    t.it(name, function()
      local file = { path = "deploy.yml", lines = lines, ansible_project = false }

      local detected = detect(file)

      t.eq(expected, detected)
    end)
  end
end)
