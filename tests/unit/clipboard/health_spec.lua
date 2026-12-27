local t = require("test.testutil")
local clipboard_health = require("pantry.clipboard.health")
local eq = t.eq

local make_sut = function(has_provider, has_put_events)
  local lines = {}
  local record = function(kind)
    return function(message)
      lines[#lines + 1] = kind .. ": " .. message
    end
  end
  local report = clipboard_health.new({
    health = { start = record("start"), ok = record("ok"), warn = record("warn"), info = record("info") },
    has = function(feature)
      return (feature == "clipboard" and has_provider) and 1 or 0
    end,
    exists = function(name)
      return (name == "##TextPutPost" and has_put_events ~= false) and 1 or 0
    end,
  })
  return report, lines
end

t.describe("clipboard health", function()
  t.it("reports the jar on and the clipboard provider found", function()
    local report, lines = make_sut(true)

    report(true)

    eq({ "start: clipboard", "ok: clipboard is on", "ok: a clipboard provider is set" }, lines)
  end)

  t.it("warns that every copy fails when there is no clipboard provider", function()
    local report, lines = make_sut(false)

    report(true)

    eq({
      "start: clipboard",
      "ok: clipboard is on",
      "warn: no clipboard provider, so every copy warns and copies nothing. See :h clipboard",
    }, lines)
  end)

  t.it("reports the jar off without checking the provider", function()
    local report, lines = make_sut(false)

    report(false)

    eq({ "start: clipboard", "ok: clipboard is set up and off" }, lines)
  end)

  t.it("says the paste flash needs Neovim 0.13 when puts fire no event", function()
    local report, lines = make_sut(true, false)

    report(true)

    eq({
      "start: clipboard",
      "ok: clipboard is on",
      "ok: a clipboard provider is set",
      "info: the paste flash needs Neovim 0.13 or newer",
    }, lines)
  end)
end)
