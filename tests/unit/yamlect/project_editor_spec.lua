local t = require("test.testutil")
local editor = require("pantry.yamlect.project_editor")
local trust = require("pantry.yamlect.trust")

local function make_sut(opts)
  local names =
    { "/repo/deploy.yml", "/repo/ops/backup.yaml", "/other/deploy.yml", "/repo/.yamlect.lua", "/repo/inventory/hosts" }
  local bo = {
    { buftype = "" },
    { buftype = "" },
    { buftype = "" },
    { buftype = "", modified = opts.modified },
    { buftype = "" },
  }
  local named = { [1] = {}, [2] = {}, [3] = {}, [5] = {} }
  local project = { root = "/repo", path = names[4] }
  local saved = ""
  local store = trust.new({
    trusted_folders = { "/repo" },
    read = function()
      return saved
    end,
    write = function(text)
      if opts.write_error then
        return nil, opts.write_error
      end
      saved = text
      return true
    end,
  })
  local notices, rechecked = {}, {}
  local sut = editor.new({
    api = {
      nvim_buf_get_name = function(buf)
        return names[buf]
      end,
      nvim_buf_is_loaded = function()
        return true
      end,
      nvim_list_bufs = function()
        return { 1, 2, 3, 4, 5 }
      end,
    },
    bo = bo,
    fs = vim.fs,
    canonical = function(name)
      return name
    end,
    find_project = function()
      return project
    end,
    read_buffer = function()
      return "return {}"
    end,
    store = store,
    applied = function(buf)
      return named[buf]
    end,
    forget_projects = function() end,
    decide_again = function(buffers)
      rechecked = buffers
    end,
    notify = function(message, level)
      notices[#notices + 1] = { message, level }
    end,
  })
  return sut, store, function()
    return rechecked
  end, notices
end

t.describe("yamlect project trust actions", function()
  t.it("rechecks the buffers it named in the affected project", function()
    local sut, _, rechecked = make_sut({})

    assert(sut.trust(1))

    t.eq({ 1, 2, 5 }, rechecked())
  end)

  t.it("records a deny that overrides folder trust", function()
    local sut, store = make_sut({})

    assert(sut.deny(1))

    t.eq("denied", store.status("/repo/.yamlect.lua", "return {}"))
  end)

  for _, action in ipairs({ "trust", "deny" }) do
    t.it("reports a failed " .. action, function()
      local sut, _, _, notices = make_sut({ write_error = "permission denied" })

      t.eq(nil, sut[action](1))
      t.eq({ { "yamlect: could not " .. action .. " project rules: permission denied", vim.log.levels.WARN } }, notices)
    end)
  end

  t.it("tells the user that approved edits take effect once written", function()
    local sut, _, _, notices = make_sut({ modified = true })

    assert(sut.trust(1))

    t.matches("trusted buffer text.*takes effect once written", notices[1][1])
  end)
end)
