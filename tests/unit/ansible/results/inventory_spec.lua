local t = require("test.testutil")
local inventory = require("pantry.ansible.results.core.inventory")
local eq = t.eq

local GRAPH = {
  "@all:",
  "  |--@ungrouped:",
  "  |  |--loner",
  "  |--@admin:",
  "  |  |--bob",
  "  |  |--yoshimo",
  "  |--@pis:",
  "  |  |--@arm:",
  "  |  |  |--bob",
}

t.describe("ansible inventory", function()
  t.it("each host appears once, in inventory order, with the groups it is in", function()
    eq({
      { name = "loner", groups = {} },
      { name = "bob", groups = { "admin", "arm" } },
      { name = "yoshimo", groups = { "admin" } },
    }, inventory.hosts(GRAPH))
  end)

  t.it("a filter matches a host by name or by group", function()
    local hosts = inventory.hosts(GRAPH)

    local names = vim.tbl_map(
      function(host)
        return host.name
      end,
      vim.tbl_filter(function(host)
        return inventory.matches(host, "ARM")
      end, hosts)
    )

    eq({ "bob" }, names)
  end)
end)
