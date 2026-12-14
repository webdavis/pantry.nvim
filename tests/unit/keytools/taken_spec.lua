local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.taken")
end

local LINES = { "local function f()", "  return call(a, b)", "end" }

local state = function()
  local registers = {}
  for register in ('"0123456789abcdefghijklmnopqrstuvwxyz-'):gmatch(".") do
    registers[register] = vim.fn.getreg(register)
  end
  local marks = {}
  for _, mark in ipairs({ "<", ">", "[", "]" }) do
    marks[mark] = vim.api.nvim_buf_get_mark(0, mark)
  end
  return {
    cursor = vim.api.nvim_win_get_cursor(0),
    view = vim.fn.winsaveview(),
    marks = marks,
    visual = vim.fn.visualmode(),
    registers = registers,
    jumps = #vim.fn.getjumplist()[1],
    operatorfunc = vim.go.operatorfunc,
    mode = vim.api.nvim_get_mode().mode,
  }
end

local marked = function()
  vim.fn.setreg("a", "kept")
  vim.api.nvim_buf_set_mark(0, "<", 1, 2, {})
  vim.api.nvim_buf_set_mark(0, ">", 1, 4, {})
  vim.api.nvim_buf_set_mark(0, "[", 3, 0, {})
  vim.api.nvim_buf_set_mark(0, "]", 3, 1, {})
end

local scratch = function(lines, cursor)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(buffer)
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, lines or LINES)
  vim.api.nvim_win_set_cursor(0, cursor or { 2, 15 })
  return buffer
end

local own = function(keys)
  return { mode = "o", keys = keys }
end

t.describe("keytools taken adapter", function()
  local buffer

  t.after_each(function()
    require("pantry.keytools.adapters.runner").disable()
    vim.api.nvim_buf_delete(buffer, { force = true })
    vim.api.nvim_exec_autocmds("SafeState", { group = "matchparen" })
  end)

  t.it("answers the text a built-in text object would take at the cursor", function()
    buffer = scratch()

    t.eq("a, b", make_sut().of(own({ "i", "(" })))
  end)

  t.it("leaves the cursor, view, marks, registers, jump list and operator function as they were", function()
    buffer = scratch()
    marked()
    vim.go.operatorfunc = "Kept"
    local before = state()

    make_sut().of(own({ "i", "(" }))

    local after = state()
    vim.go.operatorfunc = ""
    t.eq(before, after)
  end)

  t.it("leaves the change that . repeats", function()
    buffer = scratch()
    vim.cmd("normal! x")

    make_sut().of(own({ "i", "(" }))
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.cmd("normal! .")

    t.eq("ocal function f()", vim.api.nvim_buf_get_lines(0, 0, 1, true)[1])
  end)

  t.it("answers the number of lines for a take over more than one line", function()
    buffer = scratch({ "f(", "  a,", "  b", ")" }, { 2, 2 })

    t.eq({ 2, 4 }, { make_sut().of(own({ "i", "(" })), make_sut().of(own({ "i", "p" })) })
  end)

  t.it("answers nothing when the object finds nothing to take", function()
    buffer = scratch()

    t.eq(nil, make_sut().of(own({ "i", '"' })))
  end)

  t.it("reads an object whose key has a name, such as <, and types nothing after it", function()
    buffer = scratch({ "x <a, b> y" }, { 1, 4 })
    local search = vim.fn.getcharsearch()

    t.eq({ "a, b", search }, { make_sut().of(own({ "i", "<lt>" })), vim.fn.getcharsearch() })
  end)

  t.it("reads a plugin's object past a nowait prefix, leaving its visual marks and jumps undone", function()
    buffer = scratch()
    vim.cmd("normal! V\27")
    marked()
    vim.keymap.set("o", "i", function()
      error("the prefix ran")
    end, { buffer = buffer, nowait = true })
    vim.keymap.set("o", "iz", function()
      vim.cmd("normal! m'")
      vim.api.nvim_win_set_cursor(0, { 2, 9 })
      vim.cmd("normal! v")
      vim.api.nvim_win_set_cursor(0, { 2, 12 })
    end, { buffer = buffer })
    local before = state()

    local take = make_sut().of({ mode = "o", keys = { "i", "z" }, id = "plugin" })

    t.eq({ "call", before }, { take, state() })
  end)

  t.it("gives each row with an object the text it would take, and leaves the other rows alone", function()
    buffer = scratch()
    local brackets, quotes = own({ "i", "(" }), own({ "i", '"' })

    local rows = make_sut().rows({
      { key = "(", object = brackets },
      { key = '"', object = quotes },
      { key = "x" },
    })

    t.eq({ { key = "(", object = brackets, taken = "a, b" }, { key = '"', object = quotes }, { key = "x" } }, rows)
  end)

  t.it("keeps only the first 80 characters of a long take", function()
    buffer = scratch({ "f(" .. ("é"):rep(200) .. ")" }, { 1, 2 })

    t.eq(("é"):rep(80), make_sut().of(own({ "i", "(" })))
  end)

  t.it("answers nothing in a buffer over a mebibyte, without running the object", function()
    local lines = { "f(a)" }
    for index = 2, 1025 do
      lines[index] = ("x"):rep(1023)
    end
    buffer = scratch(lines, { 1, 2 })

    t.eq(nil, make_sut().of(own({ "i", "(" })))
  end)
end)
