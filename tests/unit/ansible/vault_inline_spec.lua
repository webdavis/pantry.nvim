local t = require("test.testutil")
local inline = require("pantry.ansible.vault.core.inline")
local eq = t.eq

local LINES = {
  "app:",
  "  user: admin",
  "  - db_password: !vault |",
  "      $ANSIBLE_VAULT;1.2;AES256;prod",
  "      6162",
  "      6364",
  "  port: 5432",
}

t.describe("ansible vault inline values", function()
  t.it("the cursor on the key or anywhere in the vault text finds the whole value", function()
    local found = vim.tbl_map(function(row)
      return inline.at(LINES, row)
    end, { 3, 4, 6 })

    local value = {
      row = 3,
      last = 6,
      prefix = "  - ",
      key = "db_password",
      label = "prod",
      vault = { "$ANSIBLE_VAULT;1.2;AES256;prod", "6162", "6364" },
      indent = "      ",
    }
    eq({ value, value, value }, found)
  end)

  t.it("lines outside a !vault value find nothing", function()
    eq({ nil, nil, nil }, { inline.at(LINES, 1), inline.at(LINES, 2), inline.at(LINES, 7) })
  end)

  t.it("a !vault tag without vault text under it finds nothing", function()
    eq(nil, inline.at({ "token: !vault |", "other: 1" }, 1))
  end)

  t.it("a value is written back as a !vault block under its key, with the indent it had", function()
    local block = inline.block("  - ", "db_password", { "$ANSIBLE_VAULT;1.1;AES256", "6566" }, "      ")

    eq({ "  - db_password: !vault |", "      $ANSIBLE_VAULT;1.1;AES256", "      6566" }, block)
  end)

  t.it("a plain value is read the way YAML reads it, quotes, escapes and comments included", function()
    local found = vim.tbl_map(inline.plain, {
      "token: abc123 # rotate yearly",
      '  - token: "a \\"quoted\\" \\\\ value"',
      "token: 'it''s'",
    })

    eq({
      { prefix = "", key = "token", value = "abc123" },
      { prefix = "  - ", key = "token", value = 'a "quoted" \\ value' },
      { prefix = "", key = "token", value = "it's" },
    }, found)
  end)

  t.it("a line without one plain value gives nothing to encrypt", function()
    local found = vim.tbl_map(inline.plain, {
      "app:",
      "token: !vault |",
      "list: [a, b]",
      "text: |",
      "# token: abc",
      'token: "open',
    })

    eq(
      {},
      vim.tbl_filter(function(each)
        return each ~= vim.NIL and each ~= nil
      end, found)
    )
  end)
end)
