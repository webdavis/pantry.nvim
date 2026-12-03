local t = require("test.testutil")
local changes = require("pantry.autoreload.changes")
local eq = t.eq

t.describe("autoreload changes", function()
  t.it("changed and added lines come back as ranges", function()
    eq({ { 2, 2 }, { 4, 5 } }, changes.between({ "a", "b", "c" }, { "a", "B", "c", "d", "e" }).ranges)
  end)

  t.it("removed lines give no range", function()
    eq({}, changes.between({ "a", "b", "c" }, { "a", "c" }).ranges)
  end)

  t.it("changed and added lines are counted", function()
    eq(3, changes.between({ "a", "b", "c" }, { "a", "B", "c", "d", "e" }).count)
  end)

  t.it("removed lines are counted", function()
    eq(2, changes.between({ "a", "b", "c" }, { "a" }).count)
  end)

  t.it("the notice says how many lines changed", function()
    eq("reloaded: 3 lines changed on disk", changes.notice(3))
  end)

  t.it("the notice says line for one line", function()
    eq("reloaded: 1 line changed on disk", changes.notice(1))
  end)

  t.it("there is no notice when no line changed", function()
    eq({ 0, nil }, { changes.between({ "a", "b" }, { "a", "b" }).count, changes.notice(0) })
  end)
end)
