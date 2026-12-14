local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.entry")
end

local built = function(build)
  local normal, found = make_sut().check({ src = "linw1995/nvim-mcp", build = build }, 1)
  return { normal.build, found }
end

t.describe("packtools entry build", function()
  t.it("keeps a build written as a shell command", function()
    t.eq({ "cargo install --locked --path .", {} }, built("cargo install --locked --path ."))
  end)

  t.it("keeps a build written as a list of arguments", function()
    t.eq({ { "cargo", "build", "--release" }, {} }, built({ "cargo", "build", "--release" }))
  end)

  t.it("keeps a build written as a Lua function", function()
    local update = function() end

    t.eq({ update, {} }, built(update))
  end)

  t.it("refuses a build that is no command, list of arguments or function", function()
    local message = "must be a shell command, a list of arguments or a function"

    t.eq({ nil, { { plugin = "nvim-mcp", field = "build", message = message } } }, built({}))
  end)
end)
