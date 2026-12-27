local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local SOURCE = {
  "local M = {}",
  "",
  "M.run = function(items)",
  "  for _, item in ipairs(items) do",
  "    if item.ready then",
  "      item:go()",
  "      item:rest()",
  "      item:stop()",
  "      item:log()",
  "      item:close()",
  "    end",
  "  end",
  "end",
  "",
  "return M",
}

local open_source = function()
  n.api.nvim_buf_set_lines(0, 0, -1, false, SOURCE)
  n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
  n.api.nvim_set_option_value("number", true, { win = 0 })
  n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
end

local scroll_to = function(top_line, cursor_line)
  n.fn.winrestview({ topline = top_line, lnum = cursor_line })
  n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])
end

local header_lines = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.w[win].pantry_sticky_context then
        return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
      end
    end
    return {}
  ]])
end

local use_memory_clipboard = function()
  n.exec_lua([[
    local held = { {}, "v" }
    vim.g.clipboard = {
      name = "memory",
      copy = {
        ["+"] = function(lines, regtype)
          held = { lines, regtype }
        end,
      },
      paste = {
        ["+"] = function()
          return held
        end,
      },
      cache_enabled = 0,
    }
  ]])
end

t.describe("sticky-context dials", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("<M--> shows one line fewer", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ height = 3 })]])
    open_source()
    scroll_to(6, 10)

    Helpers.type_keys("<M-->")

    eq("+1 " .. ("▼"):rep(76), screen.line(4))
  end)

  t.it("<M-=> shows one line more", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ height = 2 })]])
    open_source()
    scroll_to(6, 10)

    Helpers.type_keys("<M-=>")

    eq("5     if item.ready then", screen.line(3))
  end)

  t.it("a file starts at the height set for its filetype", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ heights = { lua = 1 } })]])
    open_source()

    scroll_to(6, 10)

    eq(
      { "  7 M.run = function(items)", "    run: 11 lines" .. (" "):rep(63), " +2 " .. ("▼"):rep(76) },
      header_lines()
    )
  end)

  t.it("a key set to false stays unmapped", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ keys = { more = false } })]])

    eq("", n.fn.maparg("<M-=>", "n"))
  end)

  t.it("a rejected key leaves the live header and its keys in place", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ height = 1 })]])
    open_source()
    scroll_to(6, 10)

    local message = t.pcall_err(n.exec_lua, [[require("pantry.sticky-context").setup({ keys = { more = true } })]])

    t.matches("pantry.sticky%-context.keys.more", message)
    eq(3, #header_lines())
    Helpers.type_keys("<M-=>")
    eq(4, #header_lines())
  end)

  t.it("disable() removes the keys", function()
    n.exec_lua([[require("pantry.sticky-context").disable()]])

    eq("", n.fn.maparg("<M-->", "n"))
  end)

  t.it("leaves the user's global mapping alone across setup and disable", function()
    n.exec_lua([[
      local jar = require("pantry.sticky-context")
      jar.disable()
      vim.keymap.set("n", "<M-=>", "<Cmd>let g:more = 1<CR>")
      jar.setup()
    ]])

    Helpers.type_keys("<M-=>")
    n.exec_lua([[require("pantry.sticky-context").disable()]])

    eq(1, n.api.nvim_get_var("more"))
    eq("<Cmd>let g:more = 1<CR>", n.fn.maparg("<M-=>", "n"))
  end)

  t.it("disabling forgets the file's in-memory height", function()
    open_source()
    scroll_to(6, 10)
    Helpers.type_keys("<M-->")
    Helpers.type_keys("<M-->")

    n.exec_lua([[
      local jar = require("pantry.sticky-context")
      jar.disable()
      jar.enable()
    ]])

    eq(4, #header_lines())
  end)

  t.it("<M-+> switches to the definitions view", function()
    open_source()
    scroll_to(6, 10)

    Helpers.type_keys("<M-+>")

    eq(("▼"):rep(76), screen.line(3))
  end)

  t.it("<M-_> switches to the definitions view when going back from everything", function()
    open_source()
    scroll_to(6, 10)

    Helpers.type_keys("<M-_>")

    eq(("▼"):rep(76), screen.line(3))
  end)

  t.it("<M-0> shows every level until the cursor moves", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ height = 1 })]])
    open_source()
    scroll_to(6, 10)

    Helpers.type_keys("<M-0>")
    local peeked = #header_lines()
    Helpers.type_keys("k")

    eq({ 4, 3 }, { peeked, #header_lines() })
  end)

  t.it("peeks through the definitions filter without changing the selected view", function()
    open_source()
    scroll_to(6, 10)
    Helpers.type_keys("<M-+>")

    Helpers.type_keys("<M-0>")
    local peeked = #header_lines()
    Helpers.type_keys("j")

    eq({ 4, 3 }, { peeked, #header_lines() })
  end)

  t.it("<M-0> shows every level even with no room above the cursor", function()
    open_source()
    scroll_to(6, 7)
    local without_room = #header_lines()

    Helpers.type_keys("<M-0>")

    eq({ 0, 4 }, { without_room, #header_lines() })
  end)

  t.it("<leader>ys copies the path to the cursor in code", function()
    use_memory_clipboard()
    open_source()
    n.api.nvim_win_set_cursor(0, { 10, 6 })

    Helpers.type_keys("<Bslash>ys")

    eq("M.run > for > if", n.fn.getreg("+"))
  end)

  t.it("<leader>ys copies a jq path in a JSON file", function()
    use_memory_clipboard()
    n.api.nvim_buf_set_lines(
      0,
      0,
      -1,
      false,
      { "{", '  "servers": [', "    {", '      "tls": {', '        "on": true', "      }", "    }", "  ]", "}" }
    )
    n.api.nvim_set_option_value("filetype", "json", { buf = 0 })
    n.api.nvim_win_set_cursor(0, { 5, 10 })

    Helpers.type_keys("<Bslash>ys")

    eq(".servers[0].tls.on", n.fn.getreg("+"))
  end)

  t.it("<leader>ys keeps jq keys with dots and spaces quoted", function()
    use_memory_clipboard()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { '{ "a.b": { "nested key": true } }' })
    n.api.nvim_set_option_value("filetype", "json", { buf = 0 })
    n.api.nvim_win_set_cursor(0, { 1, 19 })

    Helpers.type_keys("<Bslash>ys")

    eq('."a.b"."nested key"', n.fn.getreg("+"))
  end)

  t.it("<leader>ys copies the titles of the enclosing Markdown headings", function()
    use_memory_clipboard()
    n.api.nvim_buf_set_lines(0, 0, -1, false, {
      "# Getting started",
      "",
      "## Install locally ##",
      "",
      "Follow these steps.",
    })
    n.api.nvim_set_option_value("filetype", "markdown", { buf = 0 })
    n.api.nvim_win_set_cursor(0, { 5, 4 })

    Helpers.type_keys("<Bslash>ys")

    eq("Getting started > Install locally", n.fn.getreg("+"))
  end)
end)
