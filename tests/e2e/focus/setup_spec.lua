local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local f = Helpers.focusing()
local eq = t.eq

local lua = { "local function f(x)", "  if x then", "    print(x)", "  end", "end" }

local mapped = function(lhs)
  return n.exec_lua("return " .. ('vim.fn.maparg(%q, "n", false, true).buffer == 1'):format(lhs))
end

local health = function()
  n.command("checkhealth pantry")
  return table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
end

t.describe("focus setup", function()
  Helpers.new_child()

  t.it("the keys exist only while focus is on", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    eq({ false, false }, { mapped("<M-o>"), mapped("<M-i>") })
    f.call("enable")
    eq({ true, true }, { mapped("<M-o>"), mapped("<M-i>") })
    f.call("disable")
    eq({ false, false }, { mapped("<M-o>"), mapped("<M-i>") })
  end)

  t.it("<M-o> shows more and <M-i> shows less", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    f.open("lua", lua)
    f.at(3)
    f.call("enable")
    Helpers.type_keys("<M-o>")
    eq({ 1, 2, 3, 4, 5 }, f.lit())
    Helpers.type_keys("<M-i>", "<M-i>")
    eq({ 3 }, f.lit())
  end)

  t.it("the keys follow focus into another buffer", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    f.call("enable")
    n.api.nvim_set_current_buf(n.api.nvim_create_buf(true, false))
    eq(true, mapped("<M-o>"))
    f.call("disable")
    eq(false, mapped("<M-o>"))
  end)

  t.it("a buffer that focus never dims gets no keys", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    f.call("enable")
    n.api.nvim_set_current_buf(n.api.nvim_create_buf(false, true))
    eq(false, mapped("<M-o>"))
  end)

  t.it("the keys come back when Neovim reuses an empty buffer", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    f.call("enable")
    n.command("enew")
    eq(true, mapped("<M-o>"))
  end)

  t.it("a key set to false stays unmapped", function()
    n.exec_lua([[require("pantry.focus").setup({ keys = { ["<M-o>"] = false } })]])
    f.call("enable")
    eq({ false, true }, { mapped("<M-o>"), mapped("<M-i>") })
  end)

  t.it("enabled = true turns focus on at setup", function()
    f.open("lua", lua)
    f.at(3)
    n.exec_lua([[require("pantry").setup({ focus = { enabled = true } })]])
    eq({ 2, 3, 4 }, f.lit())
  end)

  t.it("checkhealth pantry says focus is set up and off until it is enabled", function()
    n.exec_lua([[require("pantry").setup({ focus = {} })]])
    eq(true, health():find("focus is set up and off", 1, true) ~= nil)
    f.call("enable")
    eq(true, health():find("focus is on", 1, true) ~= nil)
  end)

  t.it("disable() leaves the user's own map on a key set to false", function()
    n.command("nnoremap <buffer> <M-i> <Cmd>echo 'mine'<CR>")
    n.exec_lua([[require("pantry.focus").setup({ keys = { ["<M-i>"] = false } })]])
    f.call("enable")
    f.call("disable")
    eq("<Cmd>echo 'mine'<CR>", n.fn.maparg("<M-i>", "n"))
  end)

  t.it("leaves an occupied buffer-local key alone while focus is on", function()
    n.command("nnoremap <buffer> <M-i> <Cmd>echo 'mine'<CR>")
    n.exec_lua([[require("pantry.focus").setup()]])

    f.call("enable")
    local enabled = n.fn.maparg("<M-i>", "n")
    f.call("disable")
    local disabled = n.fn.maparg("<M-i>", "n")

    eq({ "<Cmd>echo 'mine'<CR>", "<Cmd>echo 'mine'<CR>" }, { enabled, disabled })
  end)

  t.it("each setup starts from the defaults and applies its keys while focus is on", function()
    n.exec_lua([[require("pantry.focus").setup({ enabled = true })]])
    n.exec_lua([[require("pantry.focus").setup({ enabled = true, keys = { ["<M-o>"] = false } })]])
    eq({ false, true }, { mapped("<M-o>"), mapped("<M-i>") })
    n.exec_lua([[require("pantry.focus").setup({ keys = { ["<M-o>"] = false } })]])
    eq({ false, false }, { n.exec_lua([[return require("pantry.focus").is_enabled()]]), mapped("<M-i>") })
  end)

  t.it("leaves a user's autocmd in a pre-existing focus group", function()
    n.exec_lua([[
      local group = vim.api.nvim_create_augroup("pantry.focus", {})
      vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "MyEvent",
        callback = function()
          vim.g.focus_test_event = true
        end,
      })
    ]])

    local called = n.exec_lua([[
      local focus = require("pantry.focus")
      focus.setup({ enabled = true })
      focus.disable()
      vim.api.nvim_exec_autocmds("User", { pattern = "MyEvent" })
      return vim.g.focus_test_event
    ]])

    eq(true, called)
  end)

  t.it("removes the default dim highlight on disable even when focus was off", function()
    n.exec_lua([[require("pantry.focus").setup()]])

    f.call("disable")
    local dim = n.api.nvim_get_hl(0, { name = "PantryFocusDim", create = false })

    eq({}, dim)
  end)

  t.it("restores the default dim highlight when focus is enabled again", function()
    n.exec_lua([[require("pantry.focus").setup({ enabled = true })]])
    f.call("disable")

    f.call("enable")
    local dim = n.api.nvim_get_hl(0, { name = "PantryFocusDim", create = false })

    eq("Comment", dim.link)
  end)

  t.it("leaves a dim highlight that the user set after setup", function()
    n.exec_lua([[require("pantry.focus").setup({ enabled = true })]])
    n.api.nvim_set_hl(0, "PantryFocusDim", { link = "String" })

    f.call("disable")
    local dim = n.api.nvim_get_hl(0, { name = "PantryFocusDim", create = false })

    eq("String", dim.link)
  end)

  t.it("names the key when its option is not a boolean", function()
    local setup = [[require("pantry.focus").setup({ keys = { ["<M-o>"] = "off" } })]]

    local err = t.pcall_err(n.exec_lua, setup)

    t.matches('pantry%.focus%.keys%["<M%-o>"%]: expected boolean, got string', err)
  end)

  t.it("names enabled when its option is not a boolean", function()
    local setup = [[require("pantry.focus").setup({ enabled = 1 })]]

    local err = t.pcall_err(n.exec_lua, setup)

    t.matches("pantry%.focus%.enabled: expected boolean, got number", err)
  end)
end)
