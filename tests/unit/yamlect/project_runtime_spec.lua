local t = require("test.testutil")
local runtime = require("pantry.yamlect.project_runtime")
local catalog = require("pantry.yamlect.catalog")

local function make_sut(buftype)
  local text = "local is = ...; return {{ type = is.gitlab }}"
  return runtime.new({
    fs = vim.fs,
    fn = {
      stdpath = function()
        return "/state"
      end,
    },
    bo = { { buftype = buftype } },
    uv = {
      constants = { O_NONBLOCK = 4 },
      fs_realpath = function(path)
        return path
      end,
      fs_open = function(path)
        if path == "/project/.yamlect.lua" then
          return 1
        end
        return nil, "missing", "ENOENT"
      end,
      fs_fstat = function()
        return { type = "file", size = #text }
      end,
      fs_read = function()
        return text
      end,
      fs_close = function()
        return true
      end,
    },
  }, { catalog = assert(catalog.new()), trusted_folders = { "/project" } }, function()
    return { root = "/project", lines = { "test: value" } }
  end, function(_, sources)
    return sources.project_info.state
  end)
end

t.describe("yamlect project source eligibility", function()
  t.it("does not load rules for a named scratch buffer", function()
    local project = make_sut("nofile")

    t.eq("absent", project.decide("/project/deploy.yml", 1))
  end)
end)
