local t = require("test.testutil")
local path = require("tests.helpers.sticky_layers")("present.path")

t.describe("sticky-context path", function()
  t.it("joins the names of the blocks around the cursor in code", function()
    local chain = {
      { kind = "class", name = "Parser", text = "class Parser:" },
      { kind = "function", name = "run", text = "    def run(self):" },
      { kind = "loop", text = "        for item in items:" },
    }

    t.eq("Parser > run > for", path.of(chain))
  end)

  t.it("writes a jq path for keys and list items", function()
    local chain = {
      { kind = "data" },
      { kind = "key", name = '"servers"' },
      { kind = "data", index = 2 },
      { kind = "key", name = "tls" },
    }

    t.eq(".servers[2].tls", path.of(chain))
  end)

  t.it("names a markdown section by its heading", function()
    local chain = {
      { kind = "section", name = "Title", text = "# Title" },
      { kind = "section", name = "Getting started", text = "## Getting started" },
    }

    t.eq("Title > Getting started", path.of(chain))
  end)

  t.it("gives an empty path outside every block", function()
    t.eq("", path.of({}))
  end)
end)
