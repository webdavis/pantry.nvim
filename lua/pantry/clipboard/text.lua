local or_miss = require("pantry.clipboard.or_miss")

local lines = function(ctx, first, last)
  return table.concat(vim.api.nvim_buf_get_lines(ctx.buf, first - 1, last, false), "\n")
end

local whole_lines = function(ctx, first, last, reason)
  local range = { from = { first, 0 }, to = { last, 0 }, regtype = "V" }
  return or_miss(lines(ctx, first, last), reason, "V", range)
end

local to_line_end = function(ctx)
  local row, col = ctx.cursor[1], ctx.cursor[2]
  local last = row + math.max(ctx.count, 1) - 1
  local text = lines(ctx, row, last):sub(col + 1):gsub("%s+$", "")
  local taken = vim.split(text, "\n", { plain = true })
  local last_col = (#taken == 1 and col or 0) + #taken[#taken] - 1
  local range = { from = { row, col }, to = { row + #taken - 1, last_col }, regtype = "v" }
  return or_miss(text, "the line is blank", nil, range)
end

local of_object = function(ctx, keys, reason)
  local text, range = ctx.object(keys)
  return or_miss(text, reason, nil, range)
end

local first_run_past = function(line, col, pattern)
  local from = 0
  while true do
    local text, first, last = unpack(vim.fn.matchstrpos(line, pattern, from))
    if first < 0 then
      return nil
    elseif last > col then
      return text, first, last
    end
    from = last
  end
end

-- The first pattern with a run under or after the cursor wins, as it does for <cword>.
local under_cursor = function(ctx, patterns, reason)
  local row, col = ctx.cursor[1], ctx.cursor[2]
  local line = lines(ctx, row, row)
  for _, pattern in ipairs(patterns) do
    local text, first, last = first_run_past(line, col, pattern)
    if text then
      return text, nil, { from = { row, first }, to = { row, last - 1 }, regtype = "v" }
    end
  end
  return nil, reason
end

local no_selection = "no text is selected"

local copies = {
  selection = {
    desc = "Copy the selection exactly as selected",
    mode = "x",
    text = function(ctx)
      return or_miss(ctx.selection, no_selection, ctx.regtype, ctx.range)
    end,
  },
  selected_lines = {
    desc = "Copy the whole lines the selection sits in",
    mode = "x",
    text = function(ctx)
      return whole_lines(ctx, ctx.first_line, ctx.last_line, "the line is empty")
    end,
  },
  line_end = {
    desc = "Copy to the last non-blank character",
    text = to_line_end,
  },
  line = {
    desc = "Copy the line",
    text = function(ctx)
      return whole_lines(ctx, ctx.cursor[1], ctx.cursor[1], "the line is empty")
    end,
  },
  buffer = {
    desc = "Copy the whole buffer",
    text = function(ctx)
      return whole_lines(ctx, 1, vim.api.nvim_buf_line_count(ctx.buf), "the buffer is empty")
    end,
  },
  paragraph = {
    desc = "Copy the paragraph",
    text = function(ctx)
      return of_object(ctx, "ap", "no paragraph here")
    end,
  },
  word = {
    desc = "Copy the word under the cursor",
    text = function(ctx)
      return under_cursor(ctx, { [[\k\+]], [[\S\+]] }, "no word here")
    end,
  },
  WORD = {
    desc = "Copy the WORD under the cursor",
    text = function(ctx)
      return under_cursor(ctx, { [[\S\+]] }, "no WORD here")
    end,
  },
  dedented = {
    desc = "Copy the selection without the indent its lines share",
    mode = "x",
    text = function(ctx)
      local dedented = ctx.selection and vim.text.indent(0, ctx.selection)
      return or_miss(dedented, no_selection, ctx.regtype, ctx.range)
    end,
  },
}

local pairs_of = {
  inside_parens = { object = "i(", label = "( ) pair" },
  inside_braces = { object = "i{", label = "{ } pair" },
  inside_brackets = { object = "i[", label = "[ ] pair" },
  inside_double_quotes = { object = 'i"', label = 'pair of " quotes' },
  inside_single_quotes = { object = "i'", label = "pair of ' quotes" },
}

for name, pair in pairs(pairs_of) do
  copies[name] = {
    desc = "Copy inside the nearest " .. pair.label,
    text = function(ctx)
      return of_object(ctx, pair.object, "no " .. pair.label .. " here")
    end,
  }
end

return copies
