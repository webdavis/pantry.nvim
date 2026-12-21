local t = require("test.testutil")

local readme_page = require("pantry.helptools.core.readme_page")

local page_of = function(markdown)
  return readme_page({ plugin = "oil.nvim", markdown = markdown })
end

t.describe("helptools readme page", function()
  t.it("opens with the file's tag and the README's first paragraph as its description", function()
    local page = page_of("# oil.nvim\n\nA file explorer\nlike a buffer.\n\nMore text.\n")

    t.eq("*oil.nvim.txt*  A file explorer like a buffer.", page[1])
  end)
end)
