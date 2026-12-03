local t = require("test.testutil")
local limit = require("pantry.linelimit.limit")

local with = function(settings)
  return vim.tbl_extend("force", { colorcolumn = "", textwidth = 0 }, settings)
end

t.describe("linelimit limit", function()
  t.it("finds no limit when nothing sets one", function()
    t.eq(nil, limit(with({})))
  end)

  t.it("puts the limit one column before an absolute colorcolumn", function()
    t.eq(99, limit(with({ colorcolumn = "100" })))
  end)

  t.it("puts the limit at textwidth for colorcolumn +1", function()
    t.eq(20, limit(with({ colorcolumn = "+1", textwidth = 20 })))
  end)

  t.it("puts the limit past textwidth for a larger relative colorcolumn", function()
    t.eq(22, limit(with({ colorcolumn = "+3", textwidth = 20 })))
  end)

  t.it("puts the limit before textwidth for a negative colorcolumn", function()
    t.eq(17, limit(with({ colorcolumn = "-2", textwidth = 20 })))
  end)

  t.it("uses the first entry of a colorcolumn list", function()
    t.eq(20, limit(with({ colorcolumn = "21,40" })))
  end)

  t.it("skips a relative colorcolumn when textwidth is unset", function()
    t.eq(80, limit(with({ colorcolumn = "+1", filetype_limit = 80 })))
  end)

  t.it("uses textwidth when there is no colorcolumn", function()
    t.eq(20, limit(with({ textwidth = 20 })))
  end)

  t.it("uses the editorconfig line length", function()
    t.eq(20, limit(with({ editorconfig_max = "20" })))
  end)

  t.it("ignores an editorconfig line length that is not a number", function()
    t.eq(nil, limit(with({ editorconfig_max = "off" })))
  end)

  t.it("uses the limit of the filetype", function()
    t.eq(80, limit(with({ filetype_limit = 80 })))
  end)

  t.it("prefers colorcolumn, then textwidth, then editorconfig, then the filetype", function()
    local all = { colorcolumn = "41", textwidth = 30, editorconfig_max = "20", filetype_limit = 10 }

    local chosen = {
      limit(all),
      limit(with({ textwidth = 30, editorconfig_max = "20", filetype_limit = 10 })),
      limit(with({ editorconfig_max = "20", filetype_limit = 10 })),
    }

    t.eq({ 40, 30, 20 }, chosen)
  end)
end)
