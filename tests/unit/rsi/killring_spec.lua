local t = require("test.testutil")
local leaks = require("tests.helpers.leaks")
local KillRing = require("pantry.rsi.killring")

local CAPACITY = 60

local make_sut = function(kills)
  local sut = leaks.track(KillRing.new(), "KillRing")
  for _, kill in ipairs(kills or {}) do
    sut.push(kill)
  end
  return sut
end

t.describe("rsi kill ring", function()
  leaks.fail_on_survivors()

  t.it("yanks the latest kill", function()
    local sut = make_sut({ "first", "second" })

    t.eq("second", sut.yank())
  end)

  t.it("yanks nothing before anything is killed", function()
    local sut = make_sut()

    t.eq(nil, sut.yank())
  end)

  t.it("ignores an empty kill", function()
    local sut = make_sut({ "first", "" })

    t.eq("first", sut.yank())
  end)

  t.it("rotates to the kill before the one it gave last", function()
    local sut = make_sut({ "first", "second" })
    sut.yank()

    t.eq("first", sut.rotate())
  end)

  t.it("rotates from the oldest kill back to the latest", function()
    local sut = make_sut({ "first", "second" })
    sut.yank()
    sut.rotate()

    t.eq("second", sut.rotate())
  end)

  t.it("yanks the latest kill again after a rotation", function()
    local sut = make_sut({ "first", "second" })
    sut.yank()
    sut.rotate()

    t.eq("second", sut.yank())
  end)

  t.it("forgets the oldest kill when it is full", function()
    local sut = make_sut({ "oldest" })
    for count = 1, CAPACITY do
      sut.push("kill " .. count)
    end
    sut.yank()
    local seen = {}

    for _ = 1, CAPACITY do
      seen[sut.rotate()] = true
    end

    t.eq(nil, seen["oldest"])
  end)
end)
