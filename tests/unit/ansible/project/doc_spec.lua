local t = require("test.testutil")
local doc = require("pantry.ansible.project.present.doc")
local eq = t.eq

t.describe("ansible docs from ansible-doc", function()
  t.it("a module shows its name, summary, description and options, required ones first", function()
    local decoded = {
      copy = {
        doc = {
          plugin_name = "ansible.builtin.copy",
          short_description = "Copy files",
          description = { "Copies a file. See M(ansible.builtin.template) and C(src)." },
          options = {
            src = { type = "path", description = { "Local path, I(relative) or B(absolute)." } },
            dest = { type = "path", required = true, description = "Remote path." },
            mode = { type = "raw", default = "0644", choices = { "0644", "0600" }, description = "The mode." },
          },
        },
      },
    }

    local lines = doc.module("copy", decoded)

    eq({
      "**ansible.builtin.copy**  Copy files",
      "",
      "Copies a file. See `ansible.builtin.template` and `src`.",
      "",
      "Options:",
      "- **dest** (path, required) Remote path.",
      '- **mode** (raw, default "0644", one of 0644, 0600) The mode.',
      "- **src** (path) Local path, *relative* or **absolute**.",
    }, lines)
  end)

  t.it("a keyword shows what it applies to, its description and its type", function()
    local decoded =
      { when = { applies_to = { "Task", "Block" }, description = "Conditional expression.", type = "list" } }

    local lines = doc.keyword("when", decoded)

    eq({ "**when**  keyword of Task, Block", "", "Conditional expression.", "Type: list" }, lines)
  end)

  t.it("a name ansible-doc does not know says there are no docs", function()
    eq(
      { { "No docs for **nosuch**." }, { "No docs for **nosuch**." } },
      { doc.module("nosuch", {}), doc.keyword("nosuch", {}) }
    )
  end)
end)
