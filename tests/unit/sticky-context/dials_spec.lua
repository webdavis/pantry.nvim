local t = require("test.testutil")
local Dials = require("tests.helpers.sticky_layers")("core.dials")

local make_sut = function(heights)
  return Dials.new(heights or { default = 4 })
end

t.describe("sticky-context dials", function()
  t.it("starts a file at the default height", function()
    local sut = make_sut({ default = 4 })

    t.eq(4, sut.height("a.lua", "lua"))
  end)

  t.it("starts a file at the height set for its filetype", function()
    local sut = make_sut({ default = 4, json = 6 })

    t.eq(6, sut.height("a.json", "json"))
  end)

  t.it("shows one more line in the file it is turned up for", function()
    local sut = make_sut({ default = 4 })

    sut.more("a.lua", "lua")

    t.eq({ 5, 4 }, { sut.height("a.lua", "lua"), sut.height("b.lua", "lua") })
  end)

  t.it("shows one line fewer when it is turned down", function()
    local sut = make_sut({ default = 4 })

    sut.fewer("a.lua", "lua")

    t.eq(3, sut.height("a.lua", "lua"))
  end)

  t.it("stops at zero when it is turned down", function()
    local sut = make_sut({ default = 1 })

    sut.fewer("a.lua", "lua")
    sut.fewer("a.lua", "lua")

    t.eq(0, sut.height("a.lua", "lua"))
  end)

  t.it("shows every level while a file is peeked at", function()
    local sut = make_sut({ default = 4 })

    sut.peek("a.lua")

    t.eq({ math.huge, 4 }, { sut.height("a.lua", "lua"), sut.height("b.lua", "lua") })
  end)

  t.it("returns to its height when the peek ends", function()
    local sut = make_sut({ default = 4 })
    sut.peek("a.lua")

    sut.end_peek("a.lua")

    t.eq(4, sut.height("a.lua", "lua"))
  end)

  t.it("starts a file in the view of everything", function()
    t.eq("everything", make_sut().view("a.lua"))
  end)

  t.it("goes to the definitions view and round again", function()
    local sut = make_sut()

    sut.next_view("a.lua")
    local second = sut.view("a.lua")
    sut.next_view("a.lua")

    t.eq({ "definitions", "everything", "everything" }, { second, sut.view("a.lua"), sut.view("b.lua") })
  end)

  t.it("goes back a view from the first to the last", function()
    local sut = make_sut()

    sut.previous_view("a.lua")

    t.eq("definitions", sut.view("a.lua"))
  end)

  t.it("says which file is peeked at", function()
    local sut = make_sut()

    sut.peek("a.lua")

    t.eq({ true, false }, { sut.is_peeked("a.lua"), sut.is_peeked("b.lua") })
  end)

  t.it("starts a file at the height it remembers", function()
    local sut = Dials.new({ default = 4 }, { ["/work/a.lua"] = 7 })

    t.eq({ 7, 4 }, { sut.height("/work/a.lua", "lua"), sut.height("/work/b.lua", "lua") })
  end)

  t.it("lists the height of each file whose dial was turned", function()
    local sut = Dials.new({ default = 4 }, { ["/work/a.lua"] = 7 })

    sut.fewer("/work/b.lua", "lua")

    t.eq({ ["/work/a.lua"] = 7, ["/work/b.lua"] = 3 }, sut.set_heights())
  end)
end)
