local t = require("test.testutil")

local make_sut = function(ports)
  return require("pantry.keytools.core.values").new(vim.tbl_extend("force", {
    taken = function() end,
    registers = function()
      return {}
    end,
  }, ports or {}))
end

t.describe("keytools live values", function()
  t.it("gives each row with an object the text it would take, and leaves the other rows alone", function()
    local brackets, quotes = { keys = { "i", "(" } }, { keys = { "i", '"' } }
    local values = make_sut({
      taken = function(object)
        return object == brackets and "a, b" or nil
      end,
    })

    local rows = values.rows(
      "n",
      { "y", "i" },
      { { key = "(", object = brackets }, { key = '"', object = quotes }, { key = "x" } }
    )

    t.eq({ { key = "(", object = brackets, value = "a, b" }, { key = '"', object = quotes }, { key = "x" } }, rows)
  end)

  t.it("lists the registers that hold something after a quote, each on one line", function()
    local values = make_sut({
      registers = function()
        return { { name = '"', text = "one\ntwo\n" }, { name = "a", text = "" }, { name = "b", text = "word" } }
      end,
    })

    local rows = values.rows("n", { '"' }, {})

    t.eq(
      { { key = '"', kind = "mapping", value = "one↵two↵" }, { key = "b", kind = "mapping", value = "word" } },
      rows
    )
  end)

  t.it("lists the registers after ctrl-r in insert and command-line mode, and nowhere else", function()
    local values = make_sut({
      registers = function()
        return { { name = "a", text = "word" } }
      end,
    })

    local shown = {
      values.rows("i", { "<C-R>" }, {}),
      values.rows("c", { "<C-R>" }, {}),
      values.rows("x", { '"' }, {}),
      values.rows("o", { '"' }, {}),
    }

    local register = { { key = "a", kind = "mapping", value = "word" } }
    t.eq({ register, register, register, {} }, shown)
  end)

  t.it("names the keys that open a menu of registers", function()
    local prefixes = make_sut().prefixes

    table.sort(prefixes, function(a, b)
      return a.mode < b.mode
    end)
    t.eq({
      { mode = "c", key = "<C-R>" },
      { mode = "i", key = "<C-R>" },
      { mode = "n", key = '"' },
      { mode = "x", key = '"' },
    }, prefixes)
  end)
end)
