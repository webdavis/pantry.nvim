local t = require("test.testutil")

local make_sut = function()
  return require("pantry.messages.core.presentation")
end

t.describe("messages presentation", function()
  t.it("puts the time, level and kind before a recorded message", function()
    local presentation = make_sut()
    local entry = { level = "error", kind = "echoerr", msg = "broken" }

    local lines = presentation.lines(entry, "09:41:05")

    t.eq({ "09:41:05 error echoerr broken" }, lines)
  end)

  t.it("shows unknown time without an empty kind column", function()
    local presentation = make_sut()
    local entry = { level = "info", kind = "", msg = "before setup" }

    local lines = presentation.lines(entry)

    t.eq({ "--:--:-- info before setup" }, lines)
  end)

  t.it("aligns each continuation with the first line of the message", function()
    local presentation = make_sut()
    local entry = { level = "info", kind = "echo", msg = "one\ntwo\nthree" }

    local lines = presentation.lines(entry, "09:41:05")

    t.eq({ "09:41:05 info echo one", "                   two", "                   three" }, lines)
  end)

  t.it("preserves blank lines in multiline messages", function()
    local presentation = make_sut()
    local entry = { level = "info", kind = "", msg = "one\n\nthree\n" }

    local lines = presentation.lines(entry)

    t.eq({ "--:--:-- info one", "              ", "              three", "              " }, lines)
  end)
end)
