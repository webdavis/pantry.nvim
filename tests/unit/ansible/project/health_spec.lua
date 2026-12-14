local t = require("test.testutil")
local health = require("pantry.ansible.project.present.health")
local eq = t.eq

t.describe("ansible project health", function()
  t.it("says when the yaml tree-sitter parser is missing, and what cannot work without it", function()
    eq({
      { "ok", "The yaml tree-sitter parser is installed, so the jar can read the project." },
      {
        "warn",
        "The yaml tree-sitter parser is missing. gf, K, the uses list, the outline, the warnings and the "
          .. "completion need it to read the project. Install it, for example with :TSInstall yaml.",
      },
    }, { health.parser(true), health.parser(false) })
  end)
end)
