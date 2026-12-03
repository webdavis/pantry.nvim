local t = require("test.testutil")
local matches = require("pantry.search.matches")
local Helpers = require("tests.helpers.search")
local buffer = Helpers.buffer
local eq = t.eq

t.describe("search matches", function()
  t.it("scan() finds every match with its row and columns", function()
    local buf = buffer({ "foo bar foo", "bar", "  foo" })
    eq({
      { row = 0, col = 0, end_col = 3 },
      { row = 0, col = 8, end_col = 11 },
      { row = 2, col = 2, end_col = 5 },
    }, matches.scan(buf, "foo"))
  end)

  t.it("scan() finds nothing for a pattern that does not compile", function()
    eq({}, matches.scan(buffer({ "foo" }), "\\(foo"))
  end)

  local use_smartcase = function()
    local ignorecase, smartcase = vim.o.ignorecase, vim.o.smartcase
    t.finally(function()
      vim.o.ignorecase, vim.o.smartcase = ignorecase, smartcase
    end)
    vim.o.ignorecase, vim.o.smartcase = true, true
  end

  t.it("scan() matches case the way 'smartcase' searches do", function()
    use_smartcase()
    local buf = buffer({ "foo Foo" })
    eq(2, #matches.scan(buf, "foo"))
    eq({ { row = 0, col = 4, end_col = 7 } }, matches.scan(buf, "Foo"))
  end)

  local starred = function(lines, keys)
    use_smartcase()
    Helpers.keep_search()
    local buf = buffer(lines)
    return vim.api.nvim_buf_call(buf, function()
      vim.cmd("silent normal! " .. keys)
      local pattern = vim.fn.getreg("/")
      return { vim.fn.searchcount().total, #matches.scan(buf, pattern) }
    end)
  end

  t.it("scan() ignores 'smartcase' after *, #, g* and g# as Neovim's own count does", function()
    for _, key in ipairs({ "*", "#", "g*", "g#" }) do
      eq({ 3, 3 }, starred({ "Foo foo", "x", "FOO" }, key))
    end
  end)

  t.it("get() scans a buffer once for a pattern", function()
    local buf = buffer({ "foo" })
    local first = matches.get(buf, "foo")
    eq({ { row = 0, col = 0, end_col = 3 } }, first)
    eq(true, rawequal(first, matches.get(buf, "foo")))
  end)

  t.it("get() scans again after the buffer changes", function()
    local buf = buffer({ "foo" })
    matches.get(buf, "foo")
    vim.api.nvim_buf_set_lines(buf, 0, 0, false, { "a foo" })
    eq({ { row = 0, col = 2, end_col = 5 }, { row = 1, col = 0, end_col = 3 } }, matches.get(buf, "foo"))
  end)
end)
