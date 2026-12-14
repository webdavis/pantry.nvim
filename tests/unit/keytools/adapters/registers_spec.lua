local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.registers")
end

local named = function(list, wanted)
  return vim.tbl_filter(function(register)
    return wanted[register.name]
  end, list)
end

t.describe("keytools registers adapter", function()
  t.before_each(function()
    vim.fn.setreg("a", "")
    vim.fn.setreg("b", "")
  end)

  t.it("reads each register's text in Neovim's order, the clipboard left out", function()
    vim.fn.setreg("b", "beta")
    vim.fn.setreg("a", { "alpha", "line" }, "l")

    local list = make_sut().list()

    t.eq({ { name = "a", text = "alpha\nline\n" }, { name = "b", text = "beta" } }, named(list, { a = true, b = true }))
    t.eq({}, named(list, { ["+"] = true, ["*"] = true }))
  end)

  t.it("keeps only the first 200 characters of a long register", function()
    vim.fn.setreg("a", ("é"):rep(500))

    t.eq(("é"):rep(200), named(make_sut().list(), { a = true })[1].text)
  end)
end)
