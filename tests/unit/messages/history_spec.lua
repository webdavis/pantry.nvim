local t = require("test.testutil")

local make_sut = function()
  return require("pantry.messages.core.history")
end

t.describe("messages history", function()
  t.it("labels recorded messages with no kind as echoes", function()
    local history = make_sut()

    local entry = history.record("", { "echoed" }, nil, 123)

    t.eq("echo", entry.kind)
  end)

  t.it("joins message chunks and preserves the arrival time", function()
    local history = make_sut()
    local text = { "written ", "report.txt" }

    local entry = history.record("echomsg", text, nil, 123)

    t.eq({ added = 123, kind = "echomsg", msg = "written report.txt", level = "info" }, entry)
  end)

  t.it("uses the message kind before its highlight", function()
    local history = make_sut()
    local highlighted = history.first_highlight_level(nil, "WarningMsg")

    local entry = history.record("echoerr", { "broken" }, highlighted, 123)

    t.eq("error", entry.level)
  end)

  t.it("uses the first warning or error highlight for other kinds", function()
    local history = make_sut()
    local normal = history.first_highlight_level(nil, "Normal")
    local warning = history.first_highlight_level(normal, "WarningMsg")

    local level = history.first_highlight_level(warning, "ErrorMsg")

    t.eq("warn", level)
  end)

  t.it("treats ErrorMsg on an ordinary echo as an error", function()
    local history = make_sut()
    local highlighted = history.first_highlight_level(nil, "ErrorMsg")

    local entry = history.record("echo", { "broken" }, highlighted, 123)

    t.eq("error", entry.level)
  end)

  t.it("keeps only nonempty lines from :messages without a time or kind", function()
    local history = make_sut()
    local output = "\nfirst\n\nsecond\n"

    local entries = history.from_messages(output)

    t.eq({ { kind = "", msg = "first", level = "info" }, { kind = "", msg = "second", level = "info" } }, entries)
  end)

  t.it("shows recorded messages newest first above the setup snapshot", function()
    local history = make_sut()
    local earlier = history.from_messages("started\nopened")
    local recorded = {
      { added = 100, kind = "echomsg", msg = "saved", level = "info" },
      { added = 100, kind = "echoerr", msg = "broken", level = "error" },
    }

    local entries = history.newest_first(earlier, recorded)

    t.eq({ recorded[2], recorded[1], earlier[2], earlier[1] }, entries)
  end)
end)
