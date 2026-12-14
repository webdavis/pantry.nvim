local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.popup")
end

local floats = function()
  return vim.tbl_filter(function(window)
    return vim.api.nvim_win_get_config(window).relative ~= ""
  end, vim.api.nvim_list_wins())
end

local rows = { { key = "a", desc = "Add", kind = "mapping" }, { key = "g", kind = "group", count = 2 } }

t.describe("keytools popup adapter", function()
  t.after_each(function()
    make_sut().hide()
  end)

  t.it("shows one row per line in a float in the bottom-right corner that never takes focus", function()
    local popup = make_sut()
    local current = vim.api.nvim_get_current_win()

    popup.show(rows)

    local window = floats()[1]
    local config = vim.api.nvim_win_get_config(window)
    t.eq({ "a  Add", "g  +2" }, vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(window), 0, -1, false))
    t.eq({ "SE", false, current }, { config.anchor, config.focusable, vim.api.nvim_get_current_win() })
    t.eq(vim.o.columns, config.col)
  end)

  t.it("leaves no buffer behind once hidden", function()
    local popup = make_sut()

    popup.show(rows)
    local buffer = vim.api.nvim_win_get_buf(floats()[1])
    popup.hide()

    t.eq(false, vim.api.nvim_buf_is_valid(buffer))
  end)
end)
