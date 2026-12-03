local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local r = require("tests.helpers.autoreload")()
local eq = t.eq

local reads = function(lines)
  n.exec_lua(
    [[
      local lines = ...
      vim.wait(2000, function()
        return vim.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), lines)
      end)
    ]],
    lines
  )
  return r.buffer()
end

local highlighted_rows = function()
  return n.exec_lua([[
    return vim.tbl_map(function(mark)
      return mark[4].hl_group == "PantryAutoreloadChange" and mark[2] + 1 or nil
    end, vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true }))
  ]])
end

t.describe("autoreload real", function()
  Helpers.new_child()

  t.it("setup follows a real file, highlights what changed and says so", function()
    r.setup()
    local path = r.file(r.folder(), "note.txt", { "one", "on disk" })
    r.open(path)
    n.exec_lua("vim.wait(200)")
    r.file(vim.fs.dirname(path), "note.txt", { "one", "two two" })
    eq(
      { { "one", "two two" }, { 2 }, { "reloaded: 1 line changed on disk" } },
      { reads({ "one", "two two" }), highlighted_rows(), r.notices() }
    )
  end)
end)
