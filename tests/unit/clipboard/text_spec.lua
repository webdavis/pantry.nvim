local t = require("test.testutil")
local Clipboard = require("tests.helpers.clipboard")
local copies = require("pantry.clipboard.text")
local eq = t.eq

local at_cursor = function(lines, cursor, count)
  local buf = Clipboard.buffer(lines, cursor)
  return { buf = buf, cursor = cursor, count = count or 0, first_line = cursor[1], last_line = cursor[1] }
end

local with_objects = function(objects, range)
  return {
    object = function(keys)
      return objects[keys], objects[keys] and range
    end,
  }
end

local text_of = function(...)
  return (...)
end

local range_of = function(...)
  return (select(3, ...))
end

local selected = { from = { 1, 6 }, to = { 2, 5 }, regtype = "v" }

local whole_lines = function(first, last)
  return { from = { first, 0 }, to = { last, 0 }, regtype = "V" }
end

t.describe("clipboard text", function()
  Clipboard.wipe_buffers_after_each()

  t.it("selection copies a selection exactly as selected", function()
    eq("x", copies.selection.mode)
    eq({ "bet\n li", "b" }, { copies.selection.text({ selection = "bet\n li", regtype = "b" }) })
  end)

  t.it("selection says its text came from the range of the selection", function()
    local ctx = { selection = "beta gamma\nsecond", regtype = "v", range = selected }

    eq(selected, range_of(copies.selection.text(ctx)))
  end)

  t.it("selected_lines copies the whole lines a selection sits in", function()
    local buf = Clipboard.buffer({ "alpha beta gamma", "second line here", "third" })
    local ctx = { buf = buf, selection = "beta gamma\nsecond", first_line = 1, last_line = 2 }

    eq("x", copies.selected_lines.mode)
    eq({ "alpha beta gamma\nsecond line here", "V", whole_lines(1, 2) }, { copies.selected_lines.text(ctx) })
  end)

  t.it("line_end copies to the last non-blank character, in normal mode only", function()
    eq(nil, copies.line_end.mode)
    eq("indented tail", text_of(copies.line_end.text(at_cursor({ "  indented tail   " }, { 1, 2 }))))
  end)

  t.it("a counted line_end reaches the end of the last counted line", function()
    local ctx = at_cursor({ "one aaa", "two bbb", "three ccc  ", "four" }, { 1, 4 }, 3)

    eq("aaa\ntwo bbb\nthree ccc", text_of(copies.line_end.text(ctx)))
  end)

  t.it("line_end refuses a blank line when it has no count", function()
    eq({ nil, "the line is blank" }, { copies.line_end.text(at_cursor({ "   " }, { 1, 0 })) })
  end)

  t.it("a counted line_end from a blank line reaches past it", function()
    eq("   \ntwo bbb", text_of(copies.line_end.text(at_cursor({ "   ", "two bbb" }, { 1, 0 }, 2))))
  end)

  t.it("line_end says its text runs from the cursor to the last non-blank character it took", function()
    local one_line = at_cursor({ "  indented tail   " }, { 1, 2 })
    eq({ from = { 1, 2 }, to = { 1, 14 }, regtype = "v" }, range_of(copies.line_end.text(one_line)))

    local counted = at_cursor({ "one aaa", "two bbb", "three ccc  ", "four" }, { 1, 4 }, 3)
    eq({ from = { 1, 4 }, to = { 3, 8 }, regtype = "v" }, range_of(copies.line_end.text(counted)))
  end)

  t.it("line copies the line", function()
    eq({ "  two", "V", whole_lines(2, 2) }, { copies.line.text(at_cursor({ "one", "  two" }, { 2, 3 })) })
  end)

  t.it("buffer copies the whole buffer", function()
    eq({ "one\n  two", "V", whole_lines(1, 2) }, { copies.buffer.text(at_cursor({ "one", "  two" }, { 2, 3 })) })
  end)

  t.it("line and buffer say why an empty line or buffer has nothing to copy", function()
    eq({ nil, "the line is empty" }, { copies.line.text(at_cursor({ "one", "" }, { 2, 0 })) })
    eq({ nil, "the buffer is empty" }, { copies.buffer.text(at_cursor({ "" }, { 1, 0 })) })
  end)

  t.it("paragraph copies the paragraph, or says there is none", function()
    eq({ "one\ntwo\n\n" }, { copies.paragraph.text(with_objects({ ap = "one\ntwo\n\n" })) })
    eq({ nil, "no paragraph here" }, { copies.paragraph.text(with_objects({})) })
  end)

  t.it("paragraph says its text came from the range of the paragraph", function()
    local ctx = with_objects({ ap = "one\ntwo\n\n" }, whole_lines(3, 5))

    eq(whole_lines(3, 5), range_of(copies.paragraph.text(ctx)))
  end)

  t.it("inside_parens copies inside the nearest ( ) pair, or says there is none", function()
    eq({ "inner text" }, { copies.inside_parens.text(with_objects({ ["i("] = "inner text" })) })
    eq({ nil, "no ( ) pair here" }, { copies.inside_parens.text(with_objects({})) })
  end)

  t.it("an inside_ copy says its text came from the range inside the pair", function()
    local inside = { from = { 1, 5 }, to = { 1, 14 }, regtype = "v" }

    eq(inside, range_of(copies.inside_parens.text(with_objects({ ["i("] = "inner text" }, inside))))
    eq(inside, range_of(copies.inside_single_quotes.text(with_objects({ ["i'"] = "inner text" }, inside))))
  end)

  t.it("paragraph and an inside_ copy read their text without a TextYankPost event", function()
    local context = require("pantry.clipboard.context")
    local yanks = {}
    local listener = vim.api.nvim_create_autocmd("TextYankPost", {
      callback = function()
        table.insert(yanks, vim.v.event.regname)
      end,
    })
    t.finally(function()
      vim.api.nvim_del_autocmd(listener)
    end)
    Clipboard.buffer({ "call(inner text)", "second line" }, { 1, 6 })

    local paragraph = text_of(copies.paragraph.text(context.read()))
    local inside = text_of(copies.inside_parens.text(context.read()))

    eq({ "call(inner text)\nsecond line\n", "inner text" }, { paragraph, inside })
    eq({}, yanks)
  end)

  t.it("each bracket and quote copy reads inside its own pair", function()
    local objects = {
      inside_braces = "i{",
      inside_brackets = "i[",
      inside_double_quotes = 'i"',
      inside_single_quotes = "i'",
    }

    for name, object in pairs(objects) do
      eq("inside " .. name, text_of(copies[name].text(with_objects({ [object] = "inside " .. name }))))
    end
    eq({ nil, "no { } pair here" }, { copies.inside_braces.text(with_objects({})) })
    eq({ nil, 'no pair of " quotes here' }, { copies.inside_double_quotes.text(with_objects({})) })
  end)

  t.it("word copies the word under the cursor", function()
    eq("some", text_of(copies.word.text(at_cursor({ "call(some.name, other)" }, { 1, 7 }))))
  end)

  t.it("word says where its word sits, also when the word starts after the cursor", function()
    local line = { "call(some.name, other)" }
    local some = { from = { 1, 5 }, to = { 1, 8 }, regtype = "v" }

    eq(some, range_of(copies.word.text(at_cursor(line, { 1, 7 }))))
    eq({ "some", nil, some }, { copies.word.text(at_cursor(line, { 1, 4 })) })
    eq("((", text_of(copies.word.text(at_cursor({ "a ((" }, { 1, 2 }))))
    eq({ nil, "no word here" }, { copies.word.text(at_cursor({ "a  " }, { 1, 2 })) })
  end)

  t.it("WORD copies the WORD under the cursor, or says there is none", function()
    eq("call(some.name,", text_of(copies.WORD.text(at_cursor({ "call(some.name, other)" }, { 1, 7 }))))
    eq({ nil, "no WORD here" }, { copies.WORD.text(at_cursor({ "" }, { 1, 0 })) })
  end)

  t.it("WORD says where its WORD sits", function()
    local ctx = at_cursor({ "call(some.name, other)" }, { 1, 7 })

    eq({ from = { 1, 0 }, to = { 1, 14 }, regtype = "v" }, range_of(copies.WORD.text(ctx)))
  end)

  t.it("dedented copies a selection without the indent its lines share", function()
    local ctx = { selection = "    if x then\n      go()\n\n    end", regtype = "V" }

    eq("x", copies.dedented.mode)
    eq({ "if x then\n  go()\n\nend", "V" }, { copies.dedented.text(ctx) })
  end)

  t.it("dedented says its text came from the range of the selection", function()
    local ctx = { selection = "  beta gamma\n  second", regtype = "v", range = selected }

    eq(selected, range_of(copies.dedented.text(ctx)))
  end)

  t.it("selection and dedented say that no text is selected when they run outside visual mode", function()
    local normal_mode = { first_line = 1, last_line = 1 }

    eq({ nil, "no text is selected" }, { copies.selection.text(normal_mode) })
    eq({ nil, "no text is selected" }, { copies.dedented.text(normal_mode) })
  end)
end)
