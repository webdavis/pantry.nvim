local t = require("test.testutil")
local edits = require("pantry.rsi.edits")
local text = require("pantry.rsi.text")

local CURSOR = "|"

local state_of = function(marked)
  local before, after = marked:match("^(.-)|(.*)$")
  local chars = text.chars(before .. after)
  return { chars = chars, cursor = #text.chars(before) }
end

local after = function(marked, edit)
  local state = state_of(marked)
  local change = edit(state)
  if not change then
    return nil
  end
  local chars =
    text.chars(text.join(state.chars, 0, change.from) .. change.text .. text.join(state.chars, change.to, #state.chars))
  return text.join(chars, 0, change.cursor) .. CURSOR .. text.join(chars, change.cursor, #chars)
end

local killed_by = function(marked, edit)
  local state = state_of(marked)
  local change = edit(state)
  return change.kill and text.join(state.chars, change.from, change.to) or nil
end

t.describe("rsi edits", function()
  t.it("moves to the start of the line", function()
    t.eq("|  foo bar", after("  foo |bar", edits.start))
  end)

  t.it("moves to the first non-blank character", function()
    t.eq("  |foo bar", after("  foo bar|", edits.first_nonblank))
  end)

  t.it("moves to the end of the line", function()
    t.eq("foo bar|", after("|foo bar", edits.end_of_line))
  end)

  t.it("declines to move past the end of the line", function()
    t.eq(nil, after("foo|", edits.end_of_line))
  end)

  t.it("moves left one character", function()
    t.eq("ab|c", after("abc|", edits.left))
  end)

  t.it("stays at the start when it moves left", function()
    t.eq("|abc", after("|abc", edits.left))
  end)

  t.it("moves right one character", function()
    t.eq("a|bc", after("|abc", edits.right))
  end)

  t.it("declines to move right at the end of the line", function()
    t.eq(nil, after("abc|", edits.right))
  end)

  t.it("moves back to the start of the word", function()
    t.eq("foo |bar", after("foo bar|", edits.word_back))
  end)

  t.it("moves forward to the end of the word", function()
    t.eq("foo| bar", after("|foo bar", edits.word_forward))
  end)

  t.it("counts a multibyte character as one when it moves by word", function()
    t.eq("|één twee", after("één| twee", edits.word_back))
  end)

  t.it("deletes the character under the cursor", function()
    t.eq("|bc", after("|abc", edits.delete_char))
  end)

  t.it("declines to delete at the end of the line", function()
    t.eq(nil, after("abc|", edits.delete_char))
  end)

  t.it("kills to the end of the line", function()
    t.eq("foo |", after("foo |bar", edits.kill_to_end))
  end)

  t.it("kills to the start of the line", function()
    t.eq("|def", after("abc |def", edits.kill_to_start))
  end)

  t.it("kills back to the indent", function()
    t.eq("  |", after("  foo bar|", edits.kill_to_indent))
  end)

  t.it("kills the indent when the cursor is inside it", function()
    t.eq("|  foo", after("  |  foo", edits.kill_to_indent))
  end)

  t.it("kills the next word", function()
    t.eq("| bar", after("|foo bar", edits.kill_word_forward))
  end)

  t.it("kills the previous word and stops at punctuation", function()
    t.eq("foo bar.|", after("foo bar.baz|", edits.kill_word_back))
  end)

  t.it("kills back to the previous space", function()
    t.eq("foo |", after("foo bar.baz  |", edits.kill_blank_word_back))
  end)

  t.it("kills back one path segment", function()
    t.eq("see /path/to/|", after("see /path/to/file|", edits.kill_path_back))
  end)

  t.it("kills the segment before a trailing slash", function()
    t.eq("see /path/|", after("see /path/to/|", edits.kill_path_back))
  end)

  t.it("kills the slash at the root of a path", function()
    t.eq("see |", after("see /|", edits.kill_path_back))
  end)

  t.it("kills a word with no slash back to the space", function()
    t.eq("see |", after("see path|", edits.kill_path_back))
  end)

  t.it("hands the killed text to the kill ring", function()
    t.eq("bar", killed_by("foo |bar", edits.kill_to_end))
  end)

  t.it("keeps a deleted character out of the kill ring", function()
    t.eq(nil, killed_by("|abc", edits.delete_char))
  end)

  t.it("uppercases the next word", function()
    t.eq("FOO| bar", after("|foo bar", edits.upcase_word))
  end)

  t.it("lowercases the next word", function()
    t.eq("foo bar| baz", after("foo| BAR baz", edits.downcase_word))
  end)

  t.it("capitalizes the next word", function()
    t.eq("foo Bar|", after("foo |bAR", edits.capitalize_word))
  end)

  t.it("changes case from the cursor inside a word", function()
    t.eq("fOO|", after("f|oo", edits.upcase_word))
  end)

  t.it("swaps the characters around the cursor", function()
    t.eq("acb|d", after("ab|cd", edits.transpose))
  end)

  t.it("swaps the last two characters at the end of the line", function()
    t.eq("abdc|", after("abcd|", edits.transpose))
  end)

  t.it("swaps the first two characters at the start of the line", function()
    t.eq("ba|c", after("|abc", edits.transpose))
  end)

  t.it("declines to swap in a line of one character", function()
    t.eq(nil, after("a|", edits.transpose))
  end)
end)
