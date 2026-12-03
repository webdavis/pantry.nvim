local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local m = Helpers.messaging()
local eq = t.eq

local target = function()
  return n.exec_lua("return " .. [[require("vim._core.ui2").cfg.msg.target]])
end

local mapped = function(lhs)
  return n.fn.maparg(lhs, "n") ~= ""
end

t.describe("messages setup", function()
  Helpers.new_child()

  t.it("ui2 sends messages to the message window by default", function()
    m.setup()
    eq("msg", target())
  end)

  t.it("a ui2 table is passed to ui2 as its options", function()
    m.setup({ ui2 = { msg = { target = "cmd" } } })
    eq("cmd", target())
  end)

  t.it("ui2 = false leaves ui2 off, so the history has only the lines of :messages", function()
    m.with_ui()
    m.setup({ ui2 = false, view = "buffer" })
    n.command("echomsg 'plain'")
    eq({ "--:--:-- info plain" }, m.history())
  end)

  t.it("a Neovim without ui2 still maps the key and shows the lines of :messages", function()
    n.exec_lua([[package.preload["vim._core.ui2"] = function() error("moved") end]])
    m.setup({ view = "buffer" })
    n.command("echomsg 'plain'")
    eq({ "--:--:-- info plain" }, m.history())
  end)

  t.it("calling setup twice keeps the existing history without recording twice", function()
    m.with_ui()
    m.setup({ view = "buffer" })
    n.command("echomsg 'before'")

    m.setup({ view = "buffer" })
    n.command("echomsg 'after'")
    local lines = m.history()

    eq({ "after", "before" }, { lines[1]:match("echomsg (.*)"), lines[2]:match("echomsg (.*)") })
    eq(2, #lines)
  end)

  t.it("setup without keys maps no key", function()
    n.exec_lua([[require("pantry").setup({ messages = {} })]])
    eq(false, mapped("<leader>nh"))
  end)

  t.it("a misspelt action fails setup with the key and the valid actions", function()
    local ok, err = pcall(m.setup, { keys = { ["<leader>x"] = "histroy" } })
    eq(false, ok)
    eq(true, err:find("histroy", 1, true) ~= nil)
    eq(true, err:find("history_buffer", 1, true) ~= nil)
  end)

  t.it("checkhealth pantry says messages is on", function()
    m.setup()
    n.command("checkhealth pantry")
    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("messages is on", 1, true) ~= nil)
  end)

  t.it("a listed key shows the history", function()
    m.setup({ ui2 = false, view = "buffer", keys = { ["<leader>mh"] = "history" } })
    n.command("echomsg 'plain'")
    Helpers.type_keys("<Bslash>mh")
    eq({ "--:--:-- info plain" }, n.api.nvim_buf_get_lines(0, 0, -1, false))
  end)

  t.it("a later setup removes the keys it no longer lists", function()
    n.exec_lua(
      [[require("pantry.messages").setup({ ui2 = false, keys = { ["<leader>ma"] = "history", ["<leader>mb"] = "history" } })]]
    )
    n.exec_lua([[require("pantry.messages").setup({ ui2 = false, keys = { ["<leader>mb"] = "history" } })]])
    eq({ false, true }, { mapped("<leader>ma"), mapped("<leader>mb") })
    n.exec_lua([[require("pantry.messages").setup({ ui2 = false, keys = {} })]])
    eq(false, mapped("<leader>mb"))
  end)

  t.it("a view function gets the entries newest first, and the buffer view is the default", function()
    n.exec_lua(
      [[_G.seen = nil
      require("pantry.messages").setup({ ui2 = false, view = function(entries) _G.seen = entries end, keys = { ["<leader>nh"] = "history" } })]]
    )
    n.command("echomsg 'one'")
    n.command("echomsg 'two'")
    Helpers.type_keys("<Bslash>nh")
    eq(
      { { kind = "", msg = "two", level = "info" }, { kind = "", msg = "one", level = "info" } },
      n.exec_lua("return _G.seen")
    )
    m.setup({ ui2 = false })
    eq({ "--:--:-- info two", "--:--:-- info one" }, m.history())
  end)

  t.it("history() opens the history in the configured view", function()
    n.exec_lua([[_G.seen = nil
      require("pantry.messages").setup({ ui2 = false, view = function(entries) _G.seen = entries end })]])
    n.command("echomsg 'one'")
    n.exec_lua([[require("pantry.messages").history()]])
    eq({ { kind = "", msg = "one", level = "info" } }, n.exec_lua("return _G.seen"))
  end)

  t.it("setup refuses a bad option by its full name before changing anything", function()
    n.exec_lua([[require("vim._core.ui2").enable = function() _G.enabled = true end]])
    local refuses = function(opts, path)
      local ok, err = pcall(n.exec_lua, "require('pantry.messages').setup(...)", opts)
      eq({ false, true }, { ok, err:find(path, 1, true) ~= nil })
    end
    refuses({ view = "auto" }, "pantry.messages.view")
    refuses({ ui2 = "yes" }, "pantry.messages.ui2")
    refuses({ keys = "x" }, "pantry.messages.keys")
    eq(false, mapped("<leader>ma"))
    eq(vim.NIL, n.exec_lua("return _G.enabled"))
  end)

  t.it("rejects malformed ui2 options by their full paths without replacing the live setup", function()
    n.exec_lua([[
      require("pantry.messages").setup({ ui2 = false, view = function() _G.original_view_used = true end })
      require("vim._core.ui2").enable = function() _G.ui2_changed = true end
    ]])
    local invalid = {
      { { enable = "yes" }, ".enable" },
      { { msg = true }, ".msg" },
      { { msg = { target = "unknown" } }, ".msg.target" },
      { { msg = { targets = { echomsg = "unknown" } } }, ".msg.targets[echomsg]" },
      { { msg = { targets = { "msg" } } }, ".msg.targets[1]" },
      { { msg = { dialog = false } }, ".msg.dialog" },
      { { msg = { pager = { height = -1 } } }, ".msg.pager.height" },
      { { msg = { msg = { timeout = -1 } } }, ".msg.msg.timeout" },
    }

    for _, example in ipairs(invalid) do
      local err = t.pcall_err(n.exec_lua, "require('pantry.messages').setup(...)", { ui2 = example[1] })
      eq(true, err:find("pantry.messages.ui2" .. example[2] .. ":", 1, true) ~= nil)
    end
    n.exec_lua([[require("pantry.messages").history()]])

    eq({ true, vim.NIL }, n.exec_lua([[return { _G.original_view_used, _G.ui2_changed or vim.NIL }]]))
  end)

  t.it("disable removes its keys and its recording, leaves your own key, and is_enabled reports it", function()
    m.with_ui()
    n.exec_lua(
      [[require("pantry.messages").setup({ keys = { ["<leader>ma"] = "history", ["<leader>mb"] = "history" } })]]
    )
    eq(true, n.exec_lua([[return require("pantry.messages").is_enabled()]]))
    n.exec_lua([[vim.keymap.set("n", "<leader>mb", "<Nop>")]])
    n.exec_lua([[require("pantry.messages").disable()]])
    eq({ false, true }, { mapped("<leader>ma"), mapped("<leader>mb") })
    eq(false, n.exec_lua([[return require("pantry.messages").is_enabled()]]))
    n.command("echomsg 'after'")
    n.exec_lua([[require("pantry.messages").history()]])
    eq({ "--:--:-- info after" }, n.api.nvim_buf_get_lines(0, 0, -1, false))
  end)

  t.it("a view function cannot change the recorded history", function()
    m.with_ui()
    n.exec_lua([[require("pantry.messages").setup({
      view = function(entries)
        _G.newest = entries[1].msg
        entries[1].msg = "changed"
      end,
    })]])
    n.command("echomsg 'one'")
    n.exec_lua([[require("pantry.messages").history()]])
    n.exec_lua([[require("pantry.messages").history()]])
    eq("one", n.exec_lua([[return _G.newest]]))
  end)

  t.it("setup refuses a key that cannot be mapped and keeps the keys it had", function()
    n.exec_lua([[require("pantry.messages").setup({ ui2 = false, keys = { ["<leader>ma"] = "history" } })]])
    local refuses = function(keys)
      local message =
        t.pcall_err(n.exec_lua, "require('pantry.messages').setup({ ui2 = false, keys = " .. keys .. " })")
      eq({ true, true }, { message:find("pantry.messages.keys", 1, true) ~= nil, mapped("<leader>ma") })
    end
    refuses([[{ [1] = "history" }]])
    refuses([[{ [""] = "history" }]])
    refuses([[{ [("a"):rep(51)] = "history" }]])
  end)

  t.it("disable removes its key under a buffer mapping of the same key", function()
    n.exec_lua([[require("pantry.messages").setup({ ui2 = false, keys = { gh = "history" } })]])
    n.exec_lua([[vim.keymap.set("n", "gh", "<Nop>", { buffer = 0 })]])
    n.exec_lua([[require("pantry.messages").disable()]])
    n.exec_lua([[vim.keymap.del("n", "gh", { buffer = 0 })]])
    eq(false, mapped("gh"))
  end)

  t.it("disable removes its key after the leader changes", function()
    n.exec_lua([[require("pantry.messages").setup({ ui2 = false, keys = { ["<leader>ma"] = "history" } })]])
    n.api.nvim_set_var("mapleader", ",")
    n.exec_lua([[require("pantry.messages").disable()]])
    eq(false, mapped("<Bslash>ma"))
  end)

  t.it("disable stops recording under a wrapper added after setup", function()
    m.with_ui()
    m.setup({ view = "buffer" })
    n.exec_lua([[
      local messages = require("vim._core.ui2.messages")
      local inner = messages.msg_show
      messages.msg_show = function(...)
        return inner(...)
      end
    ]])
    n.exec_lua([[require("pantry.messages").disable()]])
    n.command("echomsg 'after'")
    m.setup({ view = "buffer" })
    n.command("echomsg 'again'")
    local lines = m.history()
    eq({ 2, true, "--:--:-- info after" }, { #lines, lines[1]:find("again", 1, true) ~= nil, lines[2] })
  end)

  t.it("disable turns off the ui2 that setup turned on", function()
    m.with_ui()
    n.exec_lua([[
      local detach = vim.ui_detach
      vim.ui_detach = function(...)
        _G.detached = true
        return detach(...)
      end
    ]])
    m.setup()
    n.exec_lua([[require("pantry.messages").disable()]])
    eq(true, n.exec_lua([[return _G.detached == true]]))
  end)

  t.it("disable leaves on a ui2 that was on before setup", function()
    m.with_ui()
    n.exec_lua([[
      require("vim._core.ui2").enable({})
      vim.ui_detach = function()
        _G.detached = true
      end
    ]])
    m.setup()
    n.exec_lua([[require("pantry.messages").disable()]])
    eq(false, n.exec_lua([[return _G.detached == true]]))
  end)
end)
