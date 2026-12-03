local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local m = Helpers.messaging()
local eq = t.eq

local time = "%d%d:%d%d:%d%d"

local matches = function(lines, patterns)
  eq(#patterns, #lines)
  for i, pattern in ipairs(patterns) do
    eq({ i, true }, { i, lines[i]:match("^" .. pattern .. "$") ~= nil })
  end
end

t.describe("messages buffer", function()
  Helpers.new_child()

  t.it("the history lists recorded messages newest first with time, level and kind", function()
    m.with_ui()
    m.setup({ view = "buffer" })
    n.command("echomsg 'first'")
    n.exec_lua([[vim.api.nvim_echo({ { "broken" } }, true, { err = true })]])
    matches(m.history(), { time .. " error echoerr broken", time .. " info echomsg first" })
  end)

  t.it("a warning from vim.notify is recorded as a warn", function()
    m.with_ui()
    m.setup({ view = "buffer" })
    n.exec_lua([[vim.notify("careful", vim.log.levels.WARN)]])
    matches(m.history(), { time .. " warn echomsg careful" })
  end)

  t.it("a message of several lines continues on indented lines", function()
    m.with_ui()
    m.setup({ view = "buffer" })
    n.exec_lua([[vim.api.nvim_echo({ { "one\ntwo" } }, true, {})]])
    local lines = m.history()
    matches(lines, { time .. " info echomsg one", " +two" })
    eq(#lines[1] - 2, lines[2]:find("two", 1, true))
  end)

  t.it("the history buffer is read-only and q closes it", function()
    m.with_ui()
    m.setup({ view = "buffer" })
    n.command("echomsg 'first'")
    m.history()
    eq(false, n.api.nvim_get_option_value("modifiable", { buf = 0 }))
    local windows = #n.api.nvim_tabpage_list_wins(0)
    Helpers.type_keys("q")
    eq(windows - 1, #n.api.nvim_tabpage_list_wins(0))
  end)

  t.it("without recorded messages the history shows the lines of :messages", function()
    m.setup({ ui2 = false, view = "buffer" })
    n.command("echomsg 'plain'")
    eq({ "--:--:-- info plain" }, m.history())
  end)

  t.it("messages from before setup stay listed below the recorded ones", function()
    n.command("echomsg 'early'")
    m.with_ui()
    m.setup({ view = "buffer" })
    n.command("echomsg 'late'")
    matches(m.history(), { time .. " info echomsg late", "%-%-:%-%-:%-%- info early" })
  end)

  t.it("a ui2 without a msg_show handler still shows messages and records nothing", function()
    m.with_ui()
    n.exec_lua([[package.loaded["vim._core.ui2.messages"] = { msg_show = "not a function" }]])
    m.setup({ ui2 = false, view = "buffer" })
    n.command("echomsg 'plain'")
    eq("not a function", n.exec_lua("return " .. [[require("vim._core.ui2.messages").msg_show]]))
    eq({ "--:--:-- info plain" }, m.history())
  end)

  t.it("the history buffer gets its filetype after its q map, so a FileType hook can replace q", function()
    n.exec_lua([[vim.api.nvim_create_autocmd("FileType", { pattern = "pantry-messages", callback = function(args)
      vim.keymap.set("n", "q", "<Nop>", { buffer = args.buf, desc = "mine" })
    end })]])
    m.setup({ ui2 = false, view = "buffer" })
    m.history()
    eq(
      { "pantry-messages", "mine" },
      { n.api.nvim_get_option_value("filetype", { buf = 0 }), n.fn.maparg("q", "n", false, true).desc }
    )
  end)
end)
