local t = require("test.testutil")
local hover = require("pantry.ansible.project.present.hover")
local jinja = require("pantry.ansible.project.core.jinja")
local eq = t.eq

t.describe("ansible Jinja evaluation", function()
  t.it("the expression at the cursor is the braces around it, a when value, or the word under it", function()
    local line = '    msg: "{{ port + 1 }} and {{ user }}"'

    eq({ "port + 1", "user", "x is defined and y", "port" }, {
      jinja.at(line, 15),
      jinja.at(line, 32),
      jinja.at("  when: x is defined and y", 4),
      jinja.at("port: 80", 2),
    })
  end)

  t.it("the value shows for the host, and a value that needs a vault says why it is not shown", function()
    eq(
      { "**{{ port }}**", "Value for bob: `80`" },
      hover.evaluated("{{ port }}", { ok = true, host = "bob", value = 80 })
    )
    eq(
      { "**{{ secret }}**", "No value for bob. It comes from a vault, and the jar never decrypts a vault." },
      hover.evaluated("{{ secret }}", { ok = false, host = "bob", problem = "Decryption failed" })
    )
  end)
end)
