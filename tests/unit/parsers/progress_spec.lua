local t = require("test.testutil")
local Progress = require("pantry.parsers.progress")
local eq = t.eq

local make_sut = function(enabled)
  local sut = { echoed = {} }
  sut.progress = Progress.new({
    echo = function(chunks, history, opts)
      table.insert(sut.echoed, { text = chunks[1][1], history = history, opts = vim.deepcopy(opts) })
      return opts.id or #sut.echoed
    end,
    enabled = enabled,
  })
  return sut
end

t.describe("parsers progress", function()
  t.it("each install gets one progress message from pantry.parsers, updated in place", function()
    local sut = make_sut()
    local python, rust = sut.progress(), sut.progress()

    python("installing python…", "running")
    rust("installing rust…", "running")
    python("python installed", "success", 100)

    local running = { kind = "progress", source = "pantry.parsers", status = "running" }
    local success = { kind = "progress", source = "pantry.parsers", status = "success", percent = 100, id = 1 }
    eq({
      { text = "installing python…", history = true, opts = running },
      { text = "installing rust…", history = true, opts = running },
      { text = "python installed", history = true, opts = success },
    }, sut.echoed)
  end)

  t.it("progress = false shows nothing", function()
    local sut = make_sut(false)

    sut.progress()("installing python…", "running")

    eq({}, sut.echoed)
  end)
end)
