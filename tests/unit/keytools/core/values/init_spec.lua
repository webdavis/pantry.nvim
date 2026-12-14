local t = require("test.testutil")

local make_sut = function(ports)
  return require("pantry.keytools.core.values").new(vim.tbl_extend("force", {
    taken = function() end,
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
end)
