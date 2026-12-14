local t = require("test.testutil")
local Recorder = require("pantry.messages.core.recorder")

local make_sut = function(read_messages, msg_show)
  local ui2 = { msg_show = msg_show or function() end }
  local recorder = Recorder.new({
    ui2_messages = function()
      return ui2
    end,
    read_messages = read_messages,
    highlight = function()
      return "Normal"
    end,
    now = function()
      return 123
    end,
  })
  return recorder, ui2
end

t.describe("messages recorder", function()
  t.it("reads live history until an event is recorded", function()
    local output = "before setup"
    local recorder = make_sut(function()
      return output
    end)
    recorder.record()

    output = "before setup\nafter setup"
    local entries = recorder.newest_first()

    t.eq({
      { kind = "", msg = "after setup", level = "info" },
      { kind = "", msg = "before setup", level = "info" },
    }, entries)
  end)

  t.it("forwards a transient message without adding it to history", function()
    local shown
    local recorder, ui2 = make_sut(function()
      return ""
    end, function(_, content)
      shown = content[1][2]
    end)
    recorder.record()

    ui2.msg_show("echomsg", { { 0, "transient", 0 } }, false, false)
    local entries = recorder.newest_first()

    t.eq("transient", shown)
    t.eq({}, entries)
  end)
end)
