local t = require("test.testutil")
local detect = require("pantry.yamlect.builtin").detect

local cases = {
  { "names a GitLab CI configuration", ".gitlab-ci.yml", "gitlab" },
  { "names a nested GitLab CI configuration", "ops/.gitlab-ci.yaml", "gitlab" },
  { "names a prefixed GitLab CI configuration", "ops/build.gitlab-ci.yaml", "gitlab" },
  { "names a file directly in .gitlab/ci", ".gitlab/ci/build.yml", "gitlab" },
  { "does not name a nested file under .gitlab/ci", ".gitlab/ci/sub/build.yml" },
}

t.describe("yamlect built-in file names", function()
  for _, case in ipairs(cases) do
    local name, path, expected, lines = unpack(case, 1, 4)
    t.it(name, function()
      local file = { path = path, lines = lines or {}, ansible_project = false }

      local detected = detect(file)

      t.eq(expected, detected)
    end)
  end
end)
