local t = require("test.testutil")
local Helpers = require("tests.helpers")
local header = require("tests.helpers.sticky_header")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

t.describe("sticky-context header and the options of the user", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("looks the same whatever the user's options fold, bind or blend", function()
    header.open_source()
    local wrong = {}
    for _, options in ipairs({
      "foldmethod=expr foldexpr=1 foldlevel=0",
      "scrollbind",
      "cursorbind",
      "rightleft",
      "winblend=60",
      "diff",
    }) do
      n.exec_lua([[require("pantry.sticky-context").disable()]])
      n.command("set " .. options)
      n.command("silent! %foldopen!")
      n.exec_lua([[require("pantry.sticky-context").enable()]])
      header.scroll_to(6, 10)
      n.command("redraw")
      local kept = n.exec_lua([[
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          if vim.w[win].pantry_sticky_context then
            local own = vim.wo[win]
            local bound = own.scrollbind or own.cursorbind or own.diff or own.winblend > 0
            return bound and "bound or blended" or "plain"
          end
        end
        return "no header"
      ]])
      if kept ~= "plain" or screen.line(2) ~= "6   for _, item in ipairs(items) do" then
        wrong[#wrong + 1] = ("%s: %s, %s"):format(options, kept, screen.line(2))
      end
      n.command("set foldmethod& foldexpr& foldlevel& scrollbind& cursorbind& rightleft& winblend& diff&")
    end

    eq({}, wrong)
  end)
end)
