local t = require("test.testutil")

local make_sut = function()
  local seen = { loads = {} }
  local ports = {
    loader = {
      load = function(entry, why)
        seen.loads[#seen.loads + 1] = { entry.name, why }
      end,
    },
    moment = function(run)
      seen.run = run
    end,
  }
  return require("pantry.packtools.core.batch").new(ports), seen
end

t.describe("packtools batch", function()
  t.it("loads the late plugins in list order when the host says it is time", function()
    local batch, seen = make_sut()

    batch.arm({ { name = "a" }, { name = "b" } })
    t.eq({}, seen.loads)
    seen.run()

    t.eq({ { "a", "late" }, { "b", "late" } }, seen.loads)
  end)
end)
