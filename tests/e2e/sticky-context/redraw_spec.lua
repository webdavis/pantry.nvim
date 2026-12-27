local t = require("test.testutil")
local Helpers = require("tests.helpers")
local header = require("tests.helpers.sticky_header")
local n = Helpers.n
local eq = t.eq

t.describe("sticky-context header when the cursor does not move", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.before_each(function()
    header.open_source()
    header.scroll_to(6, 10)
  end)

  t.it("goes away when the filetype has no parser, and comes back with one that has", function()
    n.api.nvim_set_option_value("filetype", "text", { buf = 0 })
    local in_text = header.shows("M.run", 50)
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    local in_lua = header.shows("M.run", 50)

    eq({ false, true }, { in_text, in_lua })
  end)

  t.it("keeps a colour on every part when the colorscheme changes", function()
    n.command("colorscheme habamax")

    local colourless = n.exec_lua([[
      local colourless = {}
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          local marks = vim.api.nvim_buf_get_extmarks(vim.api.nvim_win_get_buf(win), -1, 0, -1, { details = true })
          for _, mark in ipairs(marks) do
            local group = mark[4].hl_group
            if group:find("^PantryStickyContext") and not next(vim.api.nvim_get_hl(0, { name = group, link = false })) then
              colourless[group] = true
            end
          end
        end
      end
      return vim.tbl_keys(colourless)
    ]])
    eq({}, colourless)
  end)
end)
