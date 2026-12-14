local t = require("test.testutil")
local Clipboard = require("tests.helpers.clipboard")
local context = require("pantry.clipboard.context")
local eq = t.eq

t.describe("clipboard context", function()
  Clipboard.wipe_buffers_after_each()

  local yank, borrowed, unnamed
  t.before_each(function()
    yank, borrowed, unnamed = vim.fn.getreginfo("0"), vim.fn.getreginfo("z"), vim.fn.getreginfo('"')
  end)
  t.after_each(function()
    vim.fn.setreg("0", yank)
    vim.fn.setreg("z", borrowed)
    vim.fn.setreg('"', { points_to = unnamed.points_to })
  end)

  t.it("normal mode gives the buffer, its path, the cursor and the cursor line", function()
    local buf = Clipboard.buffer({ "one", "two", "three" }, { 2, 1 })
    vim.api.nvim_buf_set_name(buf, "/pantry/note.txt")

    local ctx = context.read()

    eq({ buf, "/pantry/note.txt", { 2, 1 } }, { ctx.buf, ctx.path, ctx.cursor })
    eq({ 2, 2 }, { ctx.first_line, ctx.last_line })
    eq(nil, ctx.selection)
  end)

  t.it("the context says whether the buffer has unsaved changes", function()
    local buf = Clipboard.buffer({ "one" })
    vim.bo[buf].modified = false
    local saved = context.read().modified

    vim.bo[buf].modified = true

    eq({ false, true }, { saved, context.read().modified })
  end)

  t.it("a buffer that is not a file, such as a scratch buffer or a terminal, has no path", function()
    local buf = Clipboard.buffer({ "one" })
    vim.api.nvim_buf_set_name(buf, "/pantry/scratch")
    vim.bo[buf].buftype = "nofile"

    local ctx = context.read()

    eq({ "", "" }, { ctx.path, ctx.real_path })
  end)

  t.it("a help buffer has the path of its help file", function()
    local buf = Clipboard.buffer({ "one" })
    vim.api.nvim_buf_set_name(buf, "/pantry/doc/pantry.txt")
    vim.bo[buf].buftype = "help"

    eq("/pantry/doc/pantry.txt", context.read().path)
  end)

  t.it("a charwise selection gives its text and its lines", function()
    Clipboard.buffer({ "alpha beta gamma", "second line here" }, { 1, 6 })
    vim.cmd("normal! vee")

    local ctx = context.read()

    eq({ "beta gamma", "v" }, { ctx.selection, ctx.regtype })
    eq({ 1, 1 }, { ctx.first_line, ctx.last_line })
  end)

  t.it("a linewise selection gives the whole selected lines", function()
    Clipboard.buffer({ "alpha beta gamma", "second line here", "third" }, { 1, 6 })
    vim.cmd("normal! Vj")

    local ctx = context.read()

    eq({ "alpha beta gamma\nsecond line here", "V" }, { ctx.selection, ctx.regtype })
    eq({ 1, 2 }, { ctx.first_line, ctx.last_line })
  end)

  t.it("a selection made upwards still gives its first line first", function()
    Clipboard.buffer({ "one", "two", "three" }, { 3, 0 })
    vim.cmd("normal! Vk")

    local ctx = context.read()

    eq({ 2, 3 }, { ctx.first_line, ctx.last_line })
  end)

  t.it("a blockwise selection gives the block, not the lines it crosses", function()
    Clipboard.buffer({ "alpha beta gamma", "second line here" }, { 1, 6 })
    vim.cmd("normal! \22jll")

    local ctx = context.read()

    eq({ "bet\n li", "b" }, { ctx.selection, ctx.regtype })
  end)

  t.it("a blockwise selection taken to the end of the line keeps each line whole", function()
    Clipboard.buffer({ "abc123456", "xyz" }, { 1, 1 })
    vim.cmd("normal! \22j$")

    eq("bc123456\nyz", context.read().selection)
  end)

  t.it("a selection gives the range it covers, from one end to the other", function()
    Clipboard.buffer({ "alpha beta gamma", "second line here" }, { 1, 6 })
    vim.cmd("normal! vee")

    eq({ from = { 1, 6 }, to = { 1, 15 }, regtype = "v" }, context.read().range)
  end)

  t.it("the range of a block taken to the end of the line is as wide as its longest line", function()
    Clipboard.buffer({ "abc123456", "xyz" }, { 1, 1 })
    vim.cmd("normal! \22j$")

    eq("\0229", context.read().range.regtype)
  end)

  t.it("object gives the text of a text object at the cursor", function()
    Clipboard.buffer({ "call(inner text)" })

    eq("inner text", (context.read().object("i(")))
  end)

  t.it("object also gives the range of the text object", function()
    Clipboard.buffer({ "call(inner text)" })

    local _, range = context.read().object("i(")

    eq({ from = { 1, 5 }, to = { 1, 14 }, regtype = "v" }, range)
  end)

  t.it("the range of a linewise text object or selection covers whole lines, with no columns", function()
    Clipboard.buffer({ "kept", "", "one", "two" }, { 4, 1 })

    local _, range = context.read().object("ip")

    eq({ from = { 3, 0 }, to = { 4, 0 }, regtype = "V" }, range)
    vim.cmd("normal! Vk")
    eq({ from = { 4, 0 }, to = { 3, 0 }, regtype = "V" }, context.read().range)
  end)

  t.it("a missing or empty text object gives nothing", function()
    vim.fn.setreg("z", "stale")
    Clipboard.buffer({ "no parentheses on this line", "empty()" })

    eq(nil, (context.read().object("i(")))
    vim.api.nvim_win_set_cursor(0, { 2, 5 })
    eq(nil, (context.read().object("i(")))
  end)

  t.it("a text object that the buffer does not have gives nothing, whatever the register held", function()
    vim.fn.setreg("z", "stale")
    Clipboard.buffer({ "no quotes on this line" })

    eq(nil, (context.read().object('i"')))
  end)

  t.it("reading a text object preserves registers, cursor and change marks", function()
    Clipboard.buffer({ "kept", "", "one", "two" })
    vim.cmd("normal! yy")
    vim.fn.setreg("z", "mine")
    vim.api.nvim_win_set_cursor(0, { 4, 1 })
    local first, last = vim.fn.getpos("'["), vim.fn.getpos("']")

    local text = context.read().object("ip")

    eq("one\ntwo\n", text)
    eq({ "mine", "kept\n" }, { vim.fn.getreg("z"), vim.fn.getreg('"') })
    eq({ 4, 1 }, vim.api.nvim_win_get_cursor(0))
    eq({ first, last }, { vim.fn.getpos("'["), vim.fn.getpos("']") })
  end)

  t.it("the count typed before the key is there, and is 0 without one", function()
    Clipboard.buffer({ "one" })

    eq(0, context.read().count)
  end)

  t.it("git starts beside the buffer's file and gives nothing if it cannot start", function()
    local buf = Clipboard.buffer({ "one" })
    vim.api.nvim_buf_set_name(buf, "/work/app/note.txt")
    local host = {
      realpath = function(path)
        return path
      end,
      system = function(_, opts)
        if opts.cwd ~= "/work/app" then
          error("no such directory")
        end
        return {
          wait = function()
            return { code = 0, stdout = "abc123\n" }
          end,
        }
      end,
    }

    local commit = context.read(host).git({ "rev-parse", "HEAD" })
    vim.api.nvim_buf_set_name(Clipboard.buffer({ "one" }), "/missing/note.txt")
    local missing = context.read(host).git({ "rev-parse", "HEAD" })

    eq("abc123", commit)
    eq(nil, missing)
  end)

  t.it("a file reached through a symlink gives its real path, and git runs beside the real file", function()
    local buf = Clipboard.buffer({ "one" })
    vim.api.nvim_buf_set_name(buf, "/home/me/notes.lua")
    local ran = {}

    local ctx = context.read({
      realpath = function(path)
        return path == "/home/me/notes.lua" and "/work/app/lua/a.lua" or nil
      end,
      system = function(_, opts)
        table.insert(ran, opts.cwd)
        return {
          wait = function()
            return { code = 0, stdout = "" }
          end,
        }
      end,
    })
    ctx.git({ "status" })

    eq({ "/home/me/notes.lua", "/work/app/lua/a.lua", { "/work/app/lua" } }, { ctx.path, ctx.real_path, ran })
  end)
end)
