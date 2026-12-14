local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.spelling")
end

t.describe("keytools spelling adapter", function()
  local buffer

  t.before_each(function()
    buffer = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buffer)
    vim.api.nvim_buf_set_lines(buffer, 0, -1, true, { "the quikc fox" })
    vim.wo.spell = true
  end)

  t.after_each(function()
    vim.cmd("normal! \27")
    vim.wo.spell = false
    vim.api.nvim_buf_delete(buffer, { force = true })
    vim.api.nvim_exec_autocmds("SafeState", { group = "matchparen" })
  end)

  t.it("suggests at most nine words for a misspelled word under the cursor, leaving the cursor", function()
    vim.api.nvim_win_set_cursor(0, { 1, 6 })

    local suggestions = make_sut().suggestions()

    t.eq({ "quick", 9, { 1, 6 } }, { suggestions[1], #suggestions, vim.api.nvim_win_get_cursor(0) })
  end)

  t.it("suggests nothing for a word spelled right", function()
    vim.api.nvim_win_set_cursor(0, { 1, 11 })

    t.eq(nil, make_sut().suggestions())
  end)

  t.it("suggests for the whole selected text in visual mode, as Neovim's own z= does", function()
    vim.api.nvim_win_set_cursor(0, { 1, 4 })
    vim.cmd("normal! v5l")

    t.eq("quick ", make_sut().suggestions("x")[1])
  end)
end)
