local t = require("test.testutil")
local Helpers = require("tests.helpers")
local p = require("tests.helpers.parsers")
local n = Helpers.n
local eq = t.eq

local disable_on_progress = function(text)
  n.exec_lua(
    [[
    local text = ...
    vim.api.nvim_create_autocmd("Progress", {
      pattern = "pantry.parsers",
      callback = function(event)
        if event.data.text[1] == text then
          require("pantry.parsers").disable()
        end
      end,
    })
  ]],
    text
  )
end

t.describe("parsers progress", function()
  Helpers.new_child()

  t.it("disable from an on-demand install message finishes teardown", function()
    p.hold_timers()
    p.unbuild("python")
    p.setup({}, { "python" })
    local attached = p.open("c", "int main(void) {}")
    disable_on_progress("installing python…")

    p.open("python", "def main(): pass")
    local had_pending_check = p.tick()

    eq(false, p.is_enabled())
    eq(false, had_pending_check)
    eq(false, p.highlighted(attached))
    eq({ { 1, "installing python…", "running" }, { 1, "no longer waiting for python", "cancel" } }, p.progress())
  end)

  t.it("disable from the first batch message finishes teardown", function()
    p.hold_timers()
    disable_on_progress("installing parsers 0 of 1")

    p.setup({ ensure_installed = { "python" } })
    local had_pending_check = p.tick()
    local buf = p.open("c", "int main(void) {}")

    eq(false, p.is_enabled())
    eq(false, had_pending_check)
    eq(false, p.highlighted(buf))
    eq(
      { { 1, "installing parsers 0 of 1", "running" }, { 1, "no longer waiting for parsers", "cancel" } },
      p.progress()
    )
  end)
end)
