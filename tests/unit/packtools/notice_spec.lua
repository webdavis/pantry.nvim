local t = require("test.testutil")

local notice = require("pantry.packtools.adapters.notice")

local shown = function(run)
  local real = vim.notify
  local seen = {}
  vim.notify = function(message, level)
    seen[#seen + 1] = { message, level }
  end
  local ok, wrong = pcall(run)
  vim.notify = real
  assert(ok, wrong)
  return seen
end

t.describe("packtools notice", function()
  t.it("shows a problem as an error that names packtools and the plugin", function()
    local seen = shown(function()
      notice.problem({ plugin = "oil", field = "version", message = "must be text" })
    end)

    t.eq({ { "packtools: oil: version must be text", vim.log.levels.ERROR } }, seen)
  end)
end)
