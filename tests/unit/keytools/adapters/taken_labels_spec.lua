local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.taken")
end

t.describe("keytools taken adapter for labels", function()
  local buffer

  t.after_each(function()
    require("pantry.keytools.adapters.runner").disable()
    vim.keymap.del("o", "i")
    vim.api.nvim_buf_delete(buffer, { force = true })
    vim.api.nvim_exec_autocmds("SafeState", {})
  end)

  t.it("answers the text a labelled object takes when typed through the plugin's own key", function()
    buffer = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buffer)
    vim.api.nvim_buf_set_lines(buffer, 0, -1, false, { 'x = "quoted text"' })
    vim.api.nvim_win_set_cursor(0, { 1, 7 })
    vim.keymap.set("o", "i", function()
      return vim.fn.getcharstr() == "q" and 'i"' or "<Esc>"
    end, { expr = true })
    local inside = { mode = "o", keys = { "i" }, id = "plugin" }

    local take = make_sut().of({ mode = "o", keys = { "i", "q" }, label = true, through = inside })

    t.eq("quoted text", take)
  end)
end)
