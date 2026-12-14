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

  t.it("shows every problem of one check in one message", function()
    local seen = shown(function()
      notice.problems({
        { plugin = "flash", field = "src", message = "is missing, and so is dir" },
        { plugin = 3, message = "must be owner/repo, an address or a table" },
        { message = "the plugin list must be a table" },
      })
    end)

    t.eq({
      {
        table.concat({
          "packtools: flash: src is missing, and so is dir",
          "packtools: 3: must be owner/repo, an address or a table",
          "packtools: the plugin list must be a table",
        }, "\n"),
        vim.log.levels.ERROR,
      },
    }, seen)
  end)
end)
