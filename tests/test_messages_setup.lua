local Helpers = require("tests.helpers")
local child, hooks = Helpers.new_child()
local m = Helpers.messaging(child)
local eq = MiniTest.expect.equality

local T = MiniTest.new_set({ hooks = hooks })

local target = function()
  return child.lua_get([[require("vim._core.ui2").cfg.msg.target]])
end

local mapped = function(lhs)
  return child.fn.maparg(lhs, "n") ~= ""
end

T["ui2 sends messages to the message window by default"] = function()
  m.setup()
  eq(target(), "msg")
end

T["a view function cannot change the recorded history"] = function()
  m.with_ui()
  child.lua([[require("pantry.messages").setup({
    view = function(entries)
      _G.newest = entries[1].msg
      entries[1].msg = "changed"
    end,
    keys = { ["<leader>nh"] = "history" },
  })]])
  child.cmd("echomsg 'one'")
  child.type_keys("<Bslash>nh")
  child.type_keys("<Bslash>nh")
  eq(child.lua_get("_G.newest"), "one")
end

T["setup refuses a key that cannot be mapped and keeps the keys it had"] = function()
  child.lua([[require("pantry.messages").setup({ ui2 = false, keys = { ["<leader>ma"] = "history" } })]])
  local refuses = function(keys)
    local ok, err = pcall(child.lua, "require('pantry.messages').setup({ ui2 = false, keys = " .. keys .. " })")
    eq({ ok, err:find("pantry.messages.keys", 1, true) ~= nil, mapped("<leader>ma") }, { false, true, true })
  end
  refuses([[{ [1] = "history" }]])
  refuses([[{ [""] = "history" }]])
  refuses([[{ [("a"):rep(51)] = "history" }]])
end

T["a ui2 table is passed to ui2 as its options"] = function()
  m.setup({ ui2 = { msg = { target = "cmd" } } })
  eq(target(), "cmd")
end

T["ui2 = false leaves ui2 off, so the history has only the lines of :messages"] = function()
  m.with_ui()
  m.setup({ ui2 = false, view = "buffer" })
  child.cmd("echomsg 'plain'")
  eq(m.history(), { "--:--:-- info plain" })
end

T["a Neovim without ui2 still maps the key and shows the lines of :messages"] = function()
  child.lua([[package.preload["vim._core.ui2"] = function() error("moved") end]])
  m.setup({ view = "buffer" })
  child.cmd("echomsg 'plain'")
  eq(m.history(), { "--:--:-- info plain" })
end

T["calling setup twice records each message once"] = function()
  m.with_ui()
  m.setup({ view = "buffer" })
  m.setup({ view = "buffer" })
  child.cmd("echomsg 'once'")
  eq(#m.history(), 1)
end

T["setup without keys maps no key"] = function()
  child.lua([[require("pantry").setup({ messages = {} })]])
  eq(mapped("<leader>nh"), false)
end

T["a listed key shows the history"] = function()
  m.setup({ ui2 = false, view = "buffer", keys = { ["<leader>mh"] = "history" } })
  child.cmd("echomsg 'plain'")
  child.type_keys("<Bslash>mh")
  eq(child.api.nvim_buf_get_lines(0, 0, -1, false), { "--:--:-- info plain" })
end

T["a misspelt action fails setup with the key and the valid actions"] = function()
  local ok, err = pcall(m.setup, { keys = { ["<leader>x"] = "histroy" } })
  eq(ok, false)
  eq(err:find("histroy", 1, true) ~= nil, true)
  eq(err:find("history_buffer", 1, true) ~= nil, true)
end

T["checkhealth pantry says messages is on"] = function()
  m.setup()
  child.cmd("checkhealth pantry")
  local report = table.concat(child.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
  eq(report:find("messages is on", 1, true) ~= nil, true)
end

T["a later setup removes the keys it no longer lists"] = function()
  child.lua(
    [[require("pantry.messages").setup({ ui2 = false, keys = { ["<leader>ma"] = "history", ["<leader>mb"] = "history" } })]]
  )
  child.lua([[require("pantry.messages").setup({ ui2 = false, keys = { ["<leader>mb"] = "history" } })]])
  eq({ mapped("<leader>ma"), mapped("<leader>mb") }, { false, true })
  child.lua([[require("pantry.messages").setup({ ui2 = false, keys = {} })]])
  eq(mapped("<leader>mb"), false)
end

T["a view function gets the entries newest first, and the buffer view is the default"] = function()
  child.lua(
    [[_G.seen = nil
    require("pantry.messages").setup({ ui2 = false, view = function(entries) _G.seen = entries end, keys = { ["<leader>nh"] = "history" } })]]
  )
  child.cmd("echomsg 'one'")
  child.cmd("echomsg 'two'")
  child.type_keys("<Bslash>nh")
  eq(
    child.lua_get("_G.seen"),
    { { kind = "", msg = "two", level = "info" }, { kind = "", msg = "one", level = "info" } }
  )
  m.setup({ ui2 = false })
  eq(m.history(), { "--:--:-- info two", "--:--:-- info one" })
end

T["history() opens the history in the configured view"] = function()
  child.lua([[_G.seen = nil
    require("pantry.messages").setup({ ui2 = false, view = function(entries) _G.seen = entries end })]])
  child.cmd("echomsg 'one'")
  child.lua([[require("pantry.messages").history()]])
  eq(child.lua_get("_G.seen"), { { kind = "", msg = "one", level = "info" } })
end

T["setup refuses a bad option by its full name before changing anything"] = function()
  child.lua([[require("vim._core.ui2").enable = function() _G.enabled = true end]])
  local refuses = function(opts, path)
    local ok, err = pcall(child.lua, "require('pantry.messages').setup(...)", { opts })
    eq({ ok, err:find(path, 1, true) ~= nil }, { false, true })
  end
  refuses({ view = "snacks" }, "pantry.messages.view")
  refuses({ view = "auto" }, "pantry.messages.view")
  refuses({ ui2 = "yes" }, "pantry.messages.ui2")
  refuses({ keys = "x" }, "pantry.messages.keys")
  refuses(
    { keys = { ["<leader>ma"] = "history", ["<leader>x"] = "history_snacks" } },
    "pantry.messages.keys[<leader>x]"
  )
  eq(mapped("<leader>ma"), false)
  eq(child.lua_get("_G.enabled"), vim.NIL)
end

return T
