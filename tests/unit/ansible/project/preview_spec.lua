local t = require("test.testutil")
local placement = require("pantry.ansible.project.core.placement")
local preview = require("pantry.ansible.project.present.preview")
local eq = t.eq

t.describe("ansible template preview", function()
  t.it("a rendered template keeps its lines without the last newline, and a failure says why", function()
    local rendered = preview.lines({ ok = true, value = "a\n\nb\n" }, "bob")
    local failed = preview.lines({ ok = false, problem = "'port' is undefined" }, "bob")

    eq({ { "a", "", "b" }, { "Ansible could not render it for bob: 'port' is undefined" } }, { rendered, failed })
  end)

  t.it("the preview goes to the right of a window at least 80 columns wide, and below a narrower one", function()
    eq({ "right", "below" }, { placement.side(80), placement.side(79) })
  end)
end)
