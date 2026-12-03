local t = require("test.testutil")
local location = require("pantry.clipboard.location")
local eq = t.eq

local in_file = function(path, answers)
  return {
    path = path,
    real_path = path,
    git = function(args)
      return (answers or {})[table.concat(args, " ")]
    end,
  }
end

t.describe("clipboard location", function()
  t.it("a file in a git repository gets its path from the repository root", function()
    eq("lua/a.lua", location.path(in_file("/work/app/lua/a.lua", { ["rev-parse --show-prefix"] = "lua/" })))
    eq("a.lua", location.path(in_file("/work/app/a.lua", { ["rev-parse --show-prefix"] = "" })))
  end)

  t.it("a file outside a git repository gets its path from the working directory", function()
    eq("lua/a.lua", location.path(in_file(vim.fn.getcwd() .. "/lua/a.lua")))
  end)

  t.it("a buffer with no file has no path", function()
    eq(nil, location.path(in_file("")))
  end)

  t.it("a symlink into a git repository gets the path of the real file", function()
    local ctx = in_file("/home/me/notes.lua", { ["rev-parse --show-prefix"] = "lua/" })
    ctx.real_path = "/work/app/lua/a.lua"

    eq("lua/a.lua", location.path(ctx))
  end)

  t.it("one line is its number, and several lines are the first and the last", function()
    eq("3", location.lines({ first_line = 3, last_line = 3 }))
    eq("3-5", location.lines({ first_line = 3, last_line = 5 }))
  end)
end)
