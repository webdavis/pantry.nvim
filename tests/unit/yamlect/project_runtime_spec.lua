local t = require("test.testutil")
local runtime = require("pantry.yamlect.project_runtime")
local catalog = require("pantry.yamlect.catalog")

local function make_sut(opts)
  local text = "local is = ...; return {{ type = is.gitlab }}"
  local reads = 0
  local sut = runtime.new({
    fs = vim.fs,
    fn = {
      stdpath = function()
        return "/state"
      end,
    },
    bo = { { buftype = opts.buftype or "" } },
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
    reads = reads + 1
    return { root = "/project", lines = { "test: value" } }
  end, function(_, sources)
    return sources.project_info.state
  end)
  return sut, function()
    return reads
  end
end

t.describe("yamlect project source eligibility", function()
  t.it("does not load rules for a named scratch buffer", function()
    local project = make_sut({ buftype = "nofile" })

    t.eq("absent", project.decide("/project/deploy.yml", 1))
  end)

  t.it("never decides a URL buffer or the project's own rules file of another name", function()
    local project = make_sut({})

    local decided = {
      project.decide("fugitive:///project/.git//0/inventory/hosts", 1),
      project.decide("oil-ssh://host/project/inventory/hosts", 1),
      project.decide("/project/.yamlect.lua", 1),
      project.decide("/project/hosts", 1),
    }

    t.eq({ nil, nil, nil, "trusted" }, decided)
  end)

  t.it("answers a name-only lookup of another name without reading anything", function()
    local project, reads = make_sut({})

    local decided = project.decide("/project/inventory/hosts")

    t.eq({ nil, 0 }, { decided, reads() })
  end)
end)
