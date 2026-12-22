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

t.describe("keytools popup adapter colours", function()
  t.after_each(function()
    make_sut().hide()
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
      local before = { fg("KeytoolsKeyRarely"), fg("KeytoolsKeyNever"), fg("KeytoolsGroupNever") }
      vim.api.nvim_set_hl(0, "KeytoolsKey", { fg = 0x000064 })
      vim.api.nvim_exec_autocmds("ColorScheme", {})

      t.eq({ 0xe6e6e6, 0xb3b3b3, 0x464646 }, before)
      t.eq(0x000046, fg("KeytoolsKeyNever"))
      for _, name in ipairs({ "KeytoolsNormal", "KeytoolsKey", "KeytoolsGroup" }) do
        vim.api.nvim_set_hl(0, name, {})
      end
    end
  )

  t.it(
    "titles in the text colour, bold and italic, and the not-used-yet title mixed to 80% and the nothing-here title to 55% toward the background",
    function()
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
      local titles = { hl("KeytoolsTitle"), hl("KeytoolsTitleNever"), hl("KeytoolsTitleNothing") }
      vim.api.nvim_set_hl(0, "NormalFloat", float)
      vim.api.nvim_set_hl(0, "KeytoolsNormal", {})
      vim.api.nvim_set_hl(0, "KeytoolsTitle", {})

      t.eq({
        { fg = 0xffffff, bold = true, italic = true },
        { fg = 0xcccccc, bold = true, italic = true },
        { fg = 0x8c8c8c, bold = true, italic = true },
      }, titles)
    end
  )

  t.it("fades the text an object would take toward the background", function()
    local popup = make_sut()
    vim.api.nvim_set_hl(0, "KeytoolsNormal", { bg = 0x000000 })
    vim.api.nvim_set_hl(0, "KeytoolsTaken", { fg = 0xffffff })
    local fg = function(name)
      return vim.api.nvim_get_hl(0, { name = name }).fg
    end

    popup.show(layout)
    local faded = { fg("KeytoolsTakenRarely"), fg("KeytoolsTakenNever"), fg("KeytoolsTakenNothing") }
    vim.api.nvim_set_hl(0, "KeytoolsNormal", {})
    vim.api.nvim_set_hl(0, "KeytoolsTaken", {})

    t.eq({ 0xe6e6e6, 0xb3b3b3, 0x595959 }, faded)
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
    local faded = vim.api.nvim_get_hl(0, { name = "KeytoolsTextNever" }).fg
    vim.api.nvim_set_hl(0, "Normal", normal)
    vim.api.nvim_set_hl(0, "NormalFloat", float)
    vim.api.nvim_set_hl(0, "KeytoolsNormal", {})
    vim.api.nvim_set_hl(0, "KeytoolsText", {})

    t.eq(0x8c8c8c, faded)
  end)
end)
