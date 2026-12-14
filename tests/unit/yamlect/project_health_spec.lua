local t = require("test.testutil")
local health = require("pantry.yamlect.health")
local explanation = require("pantry.yamlect.explanation")

local function make_sut(missing)
  local warnings, infos = {}, {}
  local report = health.new({
    api = {
      nvim_get_current_buf = function()
        return 1
      end,
      nvim_buf_get_name = function()
        return "/project/deploy.yml"
      end,
    },
    health = {
      start = function() end,
      ok = function() end,
      info = function(message)
        infos[#infos + 1] = message
      end,
      warn = function(message)
        warnings[#warnings + 1] = message
      end,
    },
    project = explanation.project,
    problem = explanation.problem,
    missing_trusted_folders = missing,
    display = vim.fn.strtrans,
  })
  return report, warnings, infos
end

t.describe("yamlect health", function()
  t.it("warns about a project whose rules are blocked", function()
    local report, warnings = make_sut()

    report(function()
      return { project = { state = "blocked", path = "/project/.yamlect.lua" }, problems = {} }
    end)

    t.eq({ "Project rules: blocked (/project/.yamlect.lua)" }, warnings)
  end)

  t.it("notes trusted-folder entries absent on this machine without warning", function()
    local report, warnings, infos = make_sut({ "/missing" })

    report(function()
      return { problems = {} }
    end)

    t.eq({}, warnings)
    t.eq({ "Trusted folder does not exist: /missing" }, infos)
  end)
end)
