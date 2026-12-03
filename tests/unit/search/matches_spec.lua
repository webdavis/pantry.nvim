local t = require("test.testutil")
local matches = require("pantry.search.matches")
local eq = t.eq

t.describe("search matches", function()
  t.after_each(function()
    vim.cmd("silent! %bwipeout!")
  end)

  local buffer = function(lines)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    return buf
  end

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

  t.it("scan() matches case the way 'smartcase' searches do", function()
    vim.o.ignorecase, vim.o.smartcase = true, true
    t.finally(function()
      vim.o.ignorecase, vim.o.smartcase = false, false
    end)
    local buf = buffer({ "foo Foo" })
    eq(2, #matches.scan(buf, "foo"))
    eq({ { row = 0, col = 4, end_col = 7 } }, matches.scan(buf, "Foo"))
  end)

  local starred = function(lines, keys)
    vim.o.ignorecase, vim.o.smartcase = true, true
    local buf = buffer(lines)
    local before = vim.api.nvim_get_current_buf()
    vim.api.nvim_set_current_buf(buf)
    t.finally(function()
      vim.o.ignorecase, vim.o.smartcase = false, false
      vim.api.nvim_set_current_buf(before)
      vim.fn.setreg("/", "")
    end)
    vim.cmd("silent normal! " .. keys)
    return buf
  end

  t.it("scan() ignores 'smartcase' after *, #, g* and g# as Neovim's own count does", function()
    for _, key in ipairs({ "*", "#", "g*", "g#" }) do
      local buf = starred({ "Foo foo", "x", "FOO" }, key)
      eq({ key, 3 }, { key, vim.fn.searchcount().total })
      eq({ key, 3 }, { key, #matches.scan(buf, vim.fn.getreg("/")) })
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
