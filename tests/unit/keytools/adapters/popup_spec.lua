local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.popup")
end

local floats = function()
  return vim.tbl_filter(function(window)
    return vim.api.nvim_win_get_config(window).relative ~= ""
  end, vim.api.nvim_list_wins())
end

local layout = {
  rows = { { { " " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } }, {} },
  width = 30,
}

t.describe("keytools popup adapter", function()
  t.after_each(function()
    make_sut().hide()
  end)

  t.it(
    "shows the laid-out rows in their colours in a float in the bottom-right corner that never takes focus",
    function()
      local popup = make_sut()
      local current = vim.api.nvim_get_current_win()

      popup.show(layout)

      local window = floats()[1]
      local buffer = vim.api.nvim_win_get_buf(window)
      local config = vim.api.nvim_win_get_config(window)
      local marks = vim.tbl_map(function(mark)
        return { mark[3], mark[4].end_col, mark[4].hl_group }
      end, vim.api.nvim_buf_get_extmarks(buffer, -1, 0, -1, { details = true }))
      t.eq({ " a  Add", "" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
      t.eq({ { 1, 2, "KeytoolsKey" }, { 2, 7, "KeytoolsText" } }, marks)
      t.eq(
        { "SE", false, current, 30 },
        { config.anchor, config.focusable, vim.api.nvim_get_current_win(), config.width }
      )
    end
  )

  t.it("leaves no buffer or autocommand behind once hidden", function()
    local popup = make_sut()

    popup.show(layout)
    local buffer = vim.api.nvim_win_get_buf(floats()[1])
    popup.hide()

    t.eq({ false, 0 }, { vim.api.nvim_buf_is_valid(buffer), vim.fn.exists("#pantry.keytools.popup") })
  end)

  t.it("leaves one blank row above the status line and one blank column on the right", function()
    local popup = make_sut()

    popup.show(layout)

    local config = vim.api.nvim_win_get_config(floats()[1])
    t.eq({ vim.o.lines - vim.o.cmdheight - 2, vim.o.columns - 1 }, { config.row, config.col })
  end)

  t.it("fades an icon's own colour toward the background in the rows that use it faded", function()
    local popup = make_sut()
    vim.api.nvim_set_hl(0, "KeytoolsNormal", { bg = 0x000000 })
    vim.api.nvim_set_hl(0, "KeytoolsIconTest", { fg = 0xffffff })

    popup.show({
      rows = { { { "a", "KeytoolsIconTestRarely" }, { "b", "KeytoolsIconTestNever" } } },
      width = 30,
    })
    local faded = {
      vim.api.nvim_get_hl(0, { name = "KeytoolsIconTestRarely" }).fg,
      vim.api.nvim_get_hl(0, { name = "KeytoolsIconTestNever" }).fg,
    }
    for _, name in ipairs({ "KeytoolsNormal", "KeytoolsIconTest", "KeytoolsIconTestRarely", "KeytoolsIconTestNever" }) do
      vim.api.nvim_set_hl(0, name, {})
    end

    t.eq({ 0xc7c7c7, 0x595959 }, faded)
  end)

  t.it("is never taller, border included, than nine tenths of the editor", function()
    local popup = make_sut()
    local rows = {}
    for index = 1, 100 do
      rows[index] = {}
    end

    popup.show({ rows = rows, width = 30 })

    t.eq(math.floor(vim.o.lines * 9 / 10) - 2, vim.api.nvim_win_get_config(floats()[1]).height)
  end)

  t.it("draws the selected row across the whole row in a colour that defaults to the menu's selection", function()
    local popup = make_sut()

    popup.show(vim.tbl_extend("force", layout, { line = 1 }))

    local buffer = vim.api.nvim_win_get_buf(floats()[1])
    local lines = vim.tbl_map(function(mark)
      return { mark[2], mark[4].line_hl_group }
    end, vim.api.nvim_buf_get_extmarks(buffer, -1, 0, -1, { details = true }))
    t.eq(true, vim.list_contains(vim.tbl_map(vim.inspect, lines), vim.inspect({ 0, "KeytoolsSelected" })))
    t.eq("PmenuSel", vim.api.nvim_get_hl(0, { name = "KeytoolsSelected" }).link)
  end)
end)
