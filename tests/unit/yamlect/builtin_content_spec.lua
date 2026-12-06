local t = require("test.testutil")
local detect = require("pantry.yamlect.builtin").detect

local cases = {
  { "names a vault from its first line", "ansible.vars", { "$ANSIBLE_VAULT;1.1;AES256" } },
  { "does not find a vault after the first line", nil, { "", "$ANSIBLE_VAULT;1.1;AES256" } },
  { "does not name an empty file", nil, { "" } },
  { "applies path rules before the vault header", "docker-compose", { "$ANSIBLE_VAULT;1.1;AES256" }, "compose.yml" },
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
