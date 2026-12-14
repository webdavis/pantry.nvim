local t = require("test.testutil")

local make_sut = function()
  local clock = { ms = 0 }
  local tell = require("pantry.packtools.core.still_building")(30000, function()
    return clock.ms
  end)
  return tell, clock
end

local running = function(...)
  return vim.tbl_map(function(name)
    return { plugin = name, state = "running" }
  end, { ... })
end

t.describe("packtools still-building line", function()
  t.it("says nothing for 30 seconds, then names each plugin still building and for how long", function()
    local tell, clock = make_sut()
    local first = tell(running("avante.nvim"))
    clock.ms = 29999
    local early = tell(running("avante.nvim", "blink.nvim"))

    clock.ms = 270000

    t.eq(
      { nil, nil, "packtools: still building avante.nvim (4m30s), blink.nvim (4m0s)" },
      { first, early, tell(running("avante.nvim", "blink.nvim")) }
    )
  end)

  t.it("waits another 30 seconds after each line", function()
    local tell, clock = make_sut()
    tell(running("avante.nvim"))
    clock.ms = 30000
    tell(running("avante.nvim"))
    clock.ms = 59999
    local early = tell(running("avante.nvim"))

    clock.ms = 60000

    t.eq({ nil, "packtools: still building avante.nvim (1m0s)" }, { early, tell(running("avante.nvim")) })
  end)

  t.it("says nothing when no build is running", function()
    local tell, clock = make_sut()
    tell(running("avante.nvim"))

    clock.ms = 60000

    t.eq(nil, tell({ { plugin = "avante.nvim", state = "done" } }))
  end)
end)
