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

  t.it("draws a rounded border on a dark background in the colour scheme's colours, unless set already", function()
    local popup = make_sut()
    vim.api.nvim_set_hl(0, "KeytoolsNormal", {})
    vim.api.nvim_set_hl(0, "KeytoolsBorder", {})
    vim.api.nvim_set_hl(0, "NormalFloat", { fg = 0x111111 })
    vim.api.nvim_set_hl(0, "FloatBorder", { fg = 0x222222 })
    vim.api.nvim_set_hl(0, "KeytoolsKey", { link = "Title" })

    popup.show(layout)

    local window = floats()[1]
    local hl = function(name)
      return vim.api.nvim_get_hl(0, { name = name })
    end
    t.eq("╭", vim.api.nvim_win_get_config(window).border[1])
    t.eq("Normal:KeytoolsNormal,FloatBorder:KeytoolsBorder", vim.wo[window].winhighlight)
    t.eq({
      { fg = 0x111111, bg = 0x14161b, default = true },
      { fg = 0x222222, bg = 0x14161b, default = true },
      "Title",
      "Comment",
      "String",
    }, {
      hl("KeytoolsNormal"),
      hl("KeytoolsBorder"),
      hl("KeytoolsKey").link,
      hl("KeytoolsLegendText").link,
      hl("KeytoolsTaken").link,
    })
    t.eq(
      { true, true, true },
      { hl("KeytoolsTitle").bold, hl("KeytoolsRule").default, hl("KeytoolsLegendKey").default }
    )
    vim.api.nvim_set_hl(0, "KeytoolsKey", {})
  end)

  t.it(
    "fades the key, text and group colours toward the background, and again when the colour scheme changes",
    function()
      local popup = make_sut()
      vim.api.nvim_set_hl(0, "KeytoolsNormal", { bg = 0x000000 })
      vim.api.nvim_set_hl(0, "KeytoolsKey", { fg = 0xffffff })
      vim.api.nvim_set_hl(0, "KeytoolsGroup", { fg = 0x646464 })

      popup.show(layout)
      local fg = function(name)
        return vim.api.nvim_get_hl(0, { name = name }).fg
      end
      local before = { fg("KeytoolsKey78"), fg("KeytoolsKey35"), fg("KeytoolsGroup35") }
      vim.api.nvim_set_hl(0, "KeytoolsKey", { fg = 0x000064 })
      vim.api.nvim_exec_autocmds("ColorScheme", {})

      t.eq({ 0xc7c7c7, 0x595959, 0x232323 }, before)
      t.eq(0x000023, fg("KeytoolsKey35"))
      for _, name in ipairs({ "KeytoolsNormal", "KeytoolsKey", "KeytoolsGroup" }) do
        vim.api.nvim_set_hl(0, name, {})
      end
    end
  )

  t.it("titles in the text colour, bold and italic, and the faint titles mixed to 55% toward the background", function()
    local popup = make_sut()
    local float = vim.api.nvim_get_hl(0, { name = "NormalFloat" })
    vim.api.nvim_set_hl(0, "KeytoolsNormal", { bg = 0x000000 })
    vim.api.nvim_set_hl(0, "NormalFloat", { fg = 0xffffff })
    vim.api.nvim_set_hl(0, "KeytoolsTitle", {})
    local hl = function(name)
      local found = vim.api.nvim_get_hl(0, { name = name })
      return { fg = found.fg, bold = found.bold, italic = found.italic }
    end

    popup.show(layout)
    local titles = { hl("KeytoolsTitle"), hl("KeytoolsTitle55") }
    vim.api.nvim_set_hl(0, "NormalFloat", float)
    vim.api.nvim_set_hl(0, "KeytoolsNormal", {})
    vim.api.nvim_set_hl(0, "KeytoolsTitle", {})

    t.eq({ { fg = 0xffffff, bold = true, italic = true }, { fg = 0x8c8c8c, bold = true, italic = true } }, titles)
  end)

  t.it("fades an icon's own colour toward the background in the rows that use it faded", function()
    local popup = make_sut()
    vim.api.nvim_set_hl(0, "KeytoolsNormal", { bg = 0x000000 })
    vim.api.nvim_set_hl(0, "KeytoolsIconTest", { fg = 0xffffff })

    popup.show({
      rows = { { { "a", "KeytoolsIconTest78" }, { "b", "KeytoolsIconTest35" } } },
      width = 30,
    })
    local faded = {
      vim.api.nvim_get_hl(0, { name = "KeytoolsIconTest78" }).fg,
      vim.api.nvim_get_hl(0, { name = "KeytoolsIconTest35" }).fg,
    }
    for _, name in ipairs({ "KeytoolsNormal", "KeytoolsIconTest", "KeytoolsIconTest78", "KeytoolsIconTest35" }) do
      vim.api.nvim_set_hl(0, name, {})
    end

    t.eq({ 0xc7c7c7, 0x595959 }, faded)
  end)

  t.it("fades the text an object would take toward the background", function()
    local popup = make_sut()
    vim.api.nvim_set_hl(0, "KeytoolsNormal", { bg = 0x000000 })
    vim.api.nvim_set_hl(0, "KeytoolsTaken", { fg = 0xffffff })
    local fg = function(name)
      return vim.api.nvim_get_hl(0, { name = name }).fg
    end

    popup.show(layout)
    local faded = { fg("KeytoolsTaken78"), fg("KeytoolsTaken35") }
    vim.api.nvim_set_hl(0, "KeytoolsNormal", {})
    vim.api.nvim_set_hl(0, "KeytoolsTaken", {})

    t.eq({ 0xc7c7c7, 0x595959 }, faded)
  end)

  t.it("fades the text from Normal's colour when the float colour has no text colour", function()
    local popup = make_sut()
    local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
    local float = vim.api.nvim_get_hl(0, { name = "NormalFloat" })
    vim.api.nvim_set_hl(0, "KeytoolsNormal", { bg = 0x000000 })
    vim.api.nvim_set_hl(0, "NormalFloat", { bg = 0x101010 })
    vim.api.nvim_set_hl(0, "Normal", { fg = 0xc8c8c8 })
    vim.api.nvim_set_hl(0, "KeytoolsText", {})

    popup.show(layout)
    local faded = vim.api.nvim_get_hl(0, { name = "KeytoolsText35" }).fg
    vim.api.nvim_set_hl(0, "Normal", normal)
    vim.api.nvim_set_hl(0, "NormalFloat", float)
    vim.api.nvim_set_hl(0, "KeytoolsNormal", {})
    vim.api.nvim_set_hl(0, "KeytoolsText", {})

    t.eq(0x464646, faded)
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
end)
