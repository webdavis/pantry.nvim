local t = require("test.testutil")
local Ownership = require("pantry.parsers.fold_ownership")
local eq = t.eq

t.describe("parsers fold ownership", function()
  t.it("restores the previous value when leaving a window with an owned fold option", function()
    local previous, current, applied = "marker", "expr", "expr"

    local value, saved = Ownership.transition(previous, current, applied, true)

    eq({ "marker", "marker" }, { value, saved })
  end)

  t.it("gives up ownership if a user replaced the applied value", function()
    local previous, current, applied = "marker", "indent", "expr"

    local value, saved = Ownership.transition(previous, current, applied, true)

    eq({}, { value, saved })
  end)

  t.it("reapplies a parked option if the restored value still holds", function()
    local previous, current, applied = "marker", "marker", "expr"

    local value, saved = Ownership.transition(previous, current, applied, false)

    eq({ "expr", "marker" }, { value, saved })
  end)

  t.it("keeps ownership when a window enters with the applied value already copied in", function()
    local previous, current, applied = "manual", "expr", "expr"

    local value, saved = Ownership.transition(previous, current, applied, false)

    eq({ nil, "manual" }, { value, saved })
  end)

  t.it("keeps a fold option changed while parked", function()
    local previous, current, applied = "marker", "indent", "expr"

    local value, saved = Ownership.transition(previous, current, applied, false)

    eq({}, { value, saved })
  end)

  t.it("does not restore an option the jar never changed", function()
    local current, applied = "expr", "expr"

    local value, saved = Ownership.transition(nil, current, applied, true)

    eq({}, { value, saved })
  end)

  t.it("a split inherits the restore value of a still-owned option", function()
    local previous, current, applied = "marker", "expr", "expr"

    local inherited = Ownership.inherit(previous, current, applied, false)

    eq("marker", inherited)
  end)

  t.it("a split does not inherit ownership of a user value", function()
    local previous, current, applied = "marker", "indent", "expr"

    local inherited = Ownership.inherit(previous, current, applied, false)

    eq(nil, inherited)
  end)

  t.it("a split does not inherit parked ownership", function()
    local previous, current, applied = "marker", "expr", "expr"

    local inherited = Ownership.inherit(previous, current, applied, true)

    eq(nil, inherited)
  end)
end)
