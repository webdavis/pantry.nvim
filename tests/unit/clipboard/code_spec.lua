local t = require("test.testutil")
local Clipboard = require("tests.helpers.clipboard")
local copies = require("pantry.clipboard.code")
local eq = t.eq

local set_filetype = function(filetype)
  vim.cmd("noautocmd setlocal filetype=" .. filetype)
end

local selected = function(path)
  local buf = Clipboard.buffer({ "local a = 1", "local b = 2", "return a + b" })
  set_filetype("lua")
  return {
    buf = buf,
    path = path,
    real_path = path,
    first_line = 1,
    last_line = 2,
    selection = "local a = 1\nlocal b = 2",
    git = function()
      return "lua/"
    end,
  }
end

local in_code = function(filetype, lines, cursor)
  local buf = Clipboard.buffer(lines, cursor)
  set_filetype(filetype)
  return { buf = buf, cursor = cursor }
end

t.describe("clipboard code", function()
  Clipboard.wipe_buffers_after_each()

  t.it("code_block copies a selection as a fenced code block under its path and lines", function()
    local copy = copies.code_block

    eq("x", copy.mode)
    eq("lua/a.lua:1-2\n```lua\nlocal a = 1\nlocal b = 2\n```", copy.text(selected("/work/app/lua/a.lua")))
  end)

  t.it("a fenced code block from a buffer with no file has no path line", function()
    eq("```lua\nlocal a = 1\nlocal b = 2\n```", copies.code_block.text(selected("")))
  end)

  t.it("code_block says its text came from the range of the selection, with or without a file", function()
    local range = { from = { 1, 0 }, to = { 2, 0 }, regtype = "V" }

    for _, path in ipairs({ "/work/app/lua/a.lua", "" }) do
      local ctx = selected(path)
      ctx.range = range
      eq(range, (select(3, copies.code_block.text(ctx))))
    end
  end)

  t.it("code_block says that no text is selected when it runs outside visual mode", function()
    local ctx = selected("/work/app/lua/a.lua")
    ctx.selection = nil

    eq({ nil, "no text is selected" }, { copies.code_block.text(ctx) })
  end)

  t.it("code_block does not wrap an empty selection in a fence", function()
    local ctx = selected("")
    ctx.selection = ""

    local text, reason = copies.code_block.text(ctx)

    eq({ nil, "no text is selected" }, { text, reason })
  end)

  t.it("code_block encloses Markdown that already contains a fence", function()
    local ctx = selected("")
    set_filetype("markdown")
    ctx.selection = "Example:\n````lua\nreturn 1\n````"

    local text = copies.code_block.text(ctx)

    eq("`````markdown\nExample:\n````lua\nreturn 1\n````\n`````", text)
  end)

  t.it("symbol says where the name it copied sits", function()
    local ctx = in_code("lua", { "local function outer()", "  return 1", "end" }, { 2, 2 })

    eq({ "outer", nil, { from = { 1, 15 }, to = { 1, 19 }, regtype = "v" } }, { copies.symbol.text(ctx) })
  end)

  t.it("symbol copies the function around a call, not the function that the call names", function()
    local ctx = in_code("lua", { "local function outer()", "  print(value)", "end" }, { 2, 8 })

    eq("outer", (copies.symbol.text(ctx)))
  end)

  t.it("symbol copies the name from the parsed region under the cursor", function()
    local ctx = in_code("lua", { "local function first() end", "", "local function second() end" }, { 3, 7 })
    local parser = vim.treesitter.get_parser(ctx.buf)
    parser:set_included_regions({ { { 0, 0, 1, 0 } }, { { 2, 0, 3, 0 } } })
    parser:parse(true)

    local name = copies.symbol.text(ctx)

    eq("second", name)
  end)

  t.it("symbol copies the name a Lua function is assigned to", function()
    local field = in_code("lua", { "M.run = function()", "  return 1", "end" }, { 2, 2 })
    local variable = in_code("lua", { "local run = function()", "  return 1", "end" }, { 2, 2 })

    eq({ "M.run", nil, { from = { 1, 0 }, to = { 1, 4 }, regtype = "v" } }, { copies.symbol.text(field) })
    eq("run", (copies.symbol.text(variable)))
  end)

  t.it("symbol copies the key of a Lua table field that holds a function", function()
    local ctx = in_code("lua", { "return {", "  run = function()", "    go()", "  end,", "}" }, { 3, 4 })

    eq({ "run", nil, { from = { 2, 2 }, to = { 2, 4 }, regtype = "v" } }, { copies.symbol.text(ctx) })
  end)

  t.it("symbol copies the name a JavaScript or TypeScript function is assigned to", function()
    for _, filetype in ipairs({ "javascript", "typescript" }) do
      local arrow = in_code(filetype, { "const run = () => {", "  go();", "};" }, { 2, 2 })
      local key = in_code(filetype, { "const jar = {", "  run: function() {", "    go();", "  },", "};" }, { 3, 4 })

      eq({ "run", nil, { from = { 1, 6 }, to = { 1, 8 }, regtype = "v" } }, { copies.symbol.text(arrow) })
      eq("run", (copies.symbol.text(key)))
    end
  end)

  t.it("symbol copies a JavaScript or TypeScript class field, a property assignment, or a quoted key", function()
    for _, filetype in ipairs({ "javascript", "typescript" }) do
      local class_field = in_code(filetype, { "class Jar {", "  run = () => {", "    go();", "  };", "}" }, { 3, 4 })
      local exported = in_code(filetype, { "module.exports.run = function() {", "  go();", "};" }, { 2, 2 })
      local quoted = in_code(
        filetype,
        { "const jar = {", '  "run": function() {', "    go();", "  },", "};" },
        { 3, 4 }
      )

      eq("run", (copies.symbol.text(class_field)))
      eq("module.exports.run", (copies.symbol.text(exported)))
      eq({ "run", nil, { from = { 2, 3 }, to = { 2, 5 }, regtype = "v" } }, { copies.symbol.text(quoted) })
    end
  end)

  t.it("symbol skips a callback without a name and copies the function around it", function()
    local ctx = in_code(
      "lua",
      { "M.run = function()", "  vim.schedule(function()", "    go()", "  end)", "end" },
      { 3, 4 }
    )

    eq("M.run", (copies.symbol.text(ctx)))
  end)

  t.it("symbol says when there is no parser, or no function or class around the cursor", function()
    local copy = copies.symbol

    eq({ nil, "this buffer has no parser" }, { copy.text(in_code("pantrynone", { "plain" }, { 1, 0 })) })
    eq({ nil, "no function or class here" }, { copy.text(in_code("lua", { "local a = 1" }, { 1, 0 })) })
  end)
end)
