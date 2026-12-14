local t = require("test.testutil")
local native_count = require("pantry.search.native_count")
local eq = t.eq

t.describe("search native count", function()
  t.it("hiding adds S to 'shortmess' once, and showing takes out only the S it added", function()
    local options = { shortmess = "ltToOCF" }
    local count = native_count.new(options)

    count.hide(true)
    count.hide(true)
    local hidden = options.shortmess
    count.hide(false)

    eq({ "ltToOCFS", "ltToOCF" }, { hidden, options.shortmess })
  end)

  t.it("an S the user set stays when the count shows again", function()
    local options = { shortmess = "aS" }
    local count = native_count.new(options)

    count.hide(true)
    count.hide(false)

    eq("aS", options.shortmess)
  end)
end)
