local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.adapters.notice").new()
end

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
    local notice = make_sut()
    local seen = shown(function()
      notice.problem({ plugin = "oil", field = "version", message = "must be text" })
    end)

    t.eq({ { "packtools: oil: version must be text", vim.log.levels.ERROR } }, seen)
  end)

  t.it("shows every problem of one check in one message", function()
    local notice = make_sut()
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

  t.it("shows a problem it has already shown no more", function()
    local notice = make_sut()
    local problem = { plugin = "neogit", field = "when", message = "must be startup, late or an event description" }

    local seen = shown(function()
      notice.problem(problem)
      notice.problems({ problem, { plugin = "neogit", field = "wake", message = "must be true or false" } })
    end)

    t.eq({
      "packtools: neogit: when must be startup, late or an event description",
      "packtools: neogit: wake must be true or false",
    }, { seen[1][1], seen[2][1] })
  end)
end)
