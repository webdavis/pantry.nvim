local t = require("test.testutil")
local copies = require("pantry.clipboard.paths")
local eq = t.eq

local in_file = function(path, answers)
  return {
    path = path,
    real_path = path,
    first_line = 3,
    last_line = 3,
    git = function(args)
      return (answers or {})[table.concat(args, " ")]
    end,
  }
end

local in_repo = function()
  return in_file("/work/app/lua/a.lua", { ["rev-parse --show-prefix"] = "lua/" })
end

local no_file = { nil, "the buffer has no file" }

t.describe("clipboard paths", function()
  t.it("filename copies the file name, or says the buffer has no file", function()
    eq("a.lua", copies.filename.text(in_file("/work/app/lua/a.lua")))
    eq(no_file, { copies.filename.text(in_file("")) })
  end)

  t.it("absolute_path copies the absolute path, or says the buffer has no file", function()
    eq("/work/app/lua/a.lua", copies.absolute_path.text(in_file("/work/app/lua/a.lua")))
    eq(no_file, { copies.absolute_path.text(in_file("")) })
  end)

  t.it("folder copies the folder, or says the buffer has no file", function()
    eq("/work/app/lua", copies.folder.text(in_file("/work/app/lua/a.lua")))
    eq(no_file, { copies.folder.text(in_file("")) })
  end)

  t.it("relative_path copies the path from the project root, or says the buffer has no file", function()
    eq("lua/a.lua", copies.relative_path.text(in_repo()))
    eq(no_file, { copies.relative_path.text(in_file("")) })
  end)

  t.it("path_line copies the path and the cursor line, or says the buffer has no file", function()
    eq("lua/a.lua:3", copies.path_line.text(in_repo()))
    eq(no_file, { copies.path_line.text(in_file("")) })
  end)

  t.it("path_lines copies the path and the lines of a selection", function()
    local ctx = in_repo()
    ctx.last_line = 5

    eq("x", copies.path_lines.mode)
    eq("lua/a.lua:3-5", copies.path_lines.text(ctx))
  end)
end)
