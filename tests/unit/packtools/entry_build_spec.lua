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
end)
