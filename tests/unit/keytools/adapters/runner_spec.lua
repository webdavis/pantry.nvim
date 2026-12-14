local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.runner")
end

local scratch = function(text)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(buffer)
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, { text })
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  return buffer
end

local typed = function()
  vim.api.nvim_feedkeys("", "x", false)
end

t.describe("keytools runner adapter", function()
  local buffer

  t.after_each(function()
    make_sut().disable()
    vim.api.nvim_buf_delete(buffer, { force = true })
    vim.api.nvim_exec_autocmds("SafeState", { group = "matchparen" })
  end)

  t.it("passes keys on unmapped, after the register and the count", function()
    local runner = make_sut()
    buffer = scratch("one two three four")
    vim.keymap.set("n", "w", "x", { buffer = buffer })

    runner.pass({ "d", "w" }, 2, "a")
    typed()

    t.eq({ "three four", "one two " }, { vim.api.nvim_get_current_line(), vim.fn.getreg("a") })
  end)

  t.it("runs a file-local callback mapping through a private copy, with the count and register", function()
    local runner = make_sut()
    buffer = scratch("one")
    local seen
    vim.keymap.set("n", "<C-q>c", function()
      seen = { vim.v.count, vim.v.register }
    end, { buffer = buffer })

    runner.run({ mode = "n", keys = { "<C-Q>", "c" }, buffer = buffer }, 3, "a")
    typed()

    t.eq({ 3, "a" }, seen)
    t.eq("<Plug>(keytools-1)", vim.fn.keytrans(vim.api.nvim_buf_get_keymap(buffer, "n")[1].lhsraw))
  end)

  t.it("removes its private copies on disable and leaves the mapping it copied", function()
    local runner = make_sut()
    buffer = scratch("one")
    vim.keymap.set("n", "<C-q>d", "x", { buffer = buffer })
    runner.run({ mode = "n", keys = { "<C-Q>", "d" }, buffer = buffer })
    typed()

    runner.disable()

    t.eq(
      { "<C-Q>d" },
      vim.tbl_map(function(mapping)
        return vim.fn.keytrans(mapping.lhsraw)
      end, vim.api.nvim_buf_get_keymap(buffer, "n"))
    )
  end)

  t.it("feeds the keys before the copy unmapped and the keys after it as typed", function()
    local runner = make_sut()
    buffer = scratch("one two three")
    vim.keymap.set("o", "<C-q>w", "e", { buffer = buffer })
    vim.keymap.set("n", "<C-q>x", "x", { buffer = buffer })

    runner.run({ mode = "o", keys = { "<C-Q>", "w" }, buffer = buffer }, nil, nil, { "d" }, { "<C-Q>", "x" })
    typed()

    t.eq("two three", vim.api.nvim_get_current_line())
  end)

  t.it("runs an expression mapping with its count", function()
    local runner = make_sut()
    buffer = scratch("abcdef")
    vim.keymap.set("n", "<C-q>e", function()
      return "x"
    end, { buffer = buffer, expr = true })

    runner.run({ mode = "n", keys = { "<C-Q>", "e" }, buffer = buffer }, 2)
    typed()

    t.eq("cdef", vim.api.nvim_get_current_line())
  end)

  t.it("types a prefix again through its mappings, after the keys passed on just after it", function()
    local runner = make_sut()
    buffer = scratch("abcdef")
    vim.keymap.set("n", "Q", "x", { buffer = buffer })

    runner.again({ "Q" })
    runner.pass({ "l" })
    typed()

    t.eq("acdef", vim.api.nvim_get_current_line())
  end)
end)
