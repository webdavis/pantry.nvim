local t = require("test.testutil")
local text = require("pantry.ansible.vault.core.text")
local eq = t.eq

t.describe("ansible vault text", function()
  t.it("a vault header names its vault ID, or default when it has none", function()
    local labels = {
      text.label("$ANSIBLE_VAULT;1.1;AES256"),
      text.label("$ANSIBLE_VAULT;1.2;AES256;prod"),
      text.label("$ANSIBLE_VAULT;1.2;AES256;dev\r"),
    }

    eq({ "default", "prod", "dev" }, labels)
  end)

  t.it("a line that is not a vault header names no vault", function()
    eq({ nil, nil }, { text.label("vault_db_password: hunter2"), text.label(" $ANSIBLE_VAULT;1.1;AES256") })
  end)

  t.it("text splits into lines and says whether it ended with a newline, and joins back the same", function()
    local ended, lines_ended = "a\nb\n", { text.split("a\nb\n") }
    local open, lines_open = "a\nb", { text.split("a\nb") }

    eq({ { { "a", "b" }, true }, { { "a", "b" }, false }, ended, open }, {
      lines_ended,
      lines_open,
      text.join(lines_ended[1], lines_ended[2]),
      text.join(lines_open[1], lines_open[2]),
    })
  end)
end)
