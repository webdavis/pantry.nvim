local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local r = require("tests.helpers.autoreload")()
local eq = t.eq

local is_enabled = function()
  return n.exec_lua("return require('pantry.autoreload').is_enabled()")
end

local reloaded_file = function()
  local path = r.file(r.folder(), "note.txt")
  r.open(path)
  r.file(vim.fs.dirname(path), "note.txt", { "two two" })
  n.command("checktime")
end

local has_highlights = function()
  local namespace = n.api.nvim_get_namespaces()["pantry.autoreload"]
  return next(n.api.nvim_buf_get_extmarks(0, namespace, 0, -1, {})) ~= nil
end

t.describe("autoreload setup", function()
  Helpers.new_child()

  t.it("autosave still saves after autoreload loaded someone else's change", function()
    n.exec_lua([[
      _G.notices = {}
      vim.notify = function(message)
        table.insert(_G.notices, message)
      end
      require("pantry").setup({ autoreload = {}, autosave = {} })
    ]])
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    n.exec_lua("vim.wait(200)")
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.exec_lua([[vim.wait(2000, function() return vim.api.nvim_get_current_line() == "two two" end)]])
    r.change({ "mine" })
    r.leave()
    eq({ { "mine" }, { "reloaded note.txt (1 line)" } }, { r.on_disk(path), r.notice() })
  end)

  t.it("setting up again with every kind of feedback off reports nothing", function()
    r.setup({})
    r.setup({ highlight = false, notify = false })
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.command("checktime")
    eq({ { "two two" }, {} }, { r.buffer(), r.notices_after_collecting() })
  end)

  t.it("disable stops reporting reloads and is_enabled reports it", function()
    r.setup({})
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    local before = is_enabled()
    r.call("disable")
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.command("checktime")
    eq({ true, false, {} }, { before, is_enabled(), r.notices_after_collecting() })
  end)

  t.it("setup names the option it rejects and starts nothing", function()
    local rejected = function(opts)
      return n.exec_lua(
        [==[
          local ok, err = pcall(require("pantry.autoreload").setup, ...)
          return not ok and err:match("pantry%.autoreload[%w_.]*") or nil
        ]==],
        opts
      )
    end
    eq({
      "pantry.autoreload.highlight",
      "pantry.autoreload.highlight.timeout",
      "pantry.autoreload.highlight.timeout",
      "pantry.autoreload.notify",
      "pantry.autoreload.notfy",
      "pantry.autoreload.highlight.timout",
    }, {
      rejected({ highlight = true }),
      rejected({ highlight = { timeout = "fast" } }),
      rejected({ highlight = { timeout = -1 } }),
      rejected({ notify = "yes" }),
      rejected({ notfy = false }),
      rejected({ highlight = { timout = 5 } }),
    })
    eq(false, is_enabled())
  end)

  t.it("rejecting false leaves the active setup in place", function()
    r.setup({ highlight = false, notify = false })

    local error_path = n.exec_lua([[
      local ok, err = pcall(require("pantry.autoreload").setup, false)
      return not ok and err:match("pantry%.autoreload[%w_.]*") or nil
    ]])
    reloaded_file()

    eq({ "pantry.autoreload", true, {} }, { error_path, is_enabled(), r.notices_after_collecting() })
  end)

  t.it("disable stops the disk watcher", function()
    r.setup({})

    r.call("disable")

    eq({}, n.api.nvim_get_autocmds({ group = "pantry.disk" }))
  end)

  t.it("stopping the last watcher forgets an autoreload-only baseline", function()
    r.open(r.file(r.folder(), "note.txt"))
    r.setup({})
    local state = function()
      return n.exec_lua([[return require("pantry.disk").state(0)]])
    end

    local before = state()
    r.call("disable")

    eq({ "same", "changed" }, { before, state() })
  end)

  t.it("restarting the watcher does not make an outside change safe for manual sudo", function()
    local folder = r.folder()
    r.open(r.file(folder, "note.txt"))
    r.setup({ highlight = false, notify = false })
    n.exec_lua([[
      require("pantry.savetools").setup()
      vim.bo.autoread = false
      _G.sudo_prompts = 0
      vim.fn.inputsecret = function()
        _G.sudo_prompts = _G.sudo_prompts + 1
        return ""
      end
    ]])
    r.change({ "mine" })
    r.call("disable")
    n.exec_lua([[require("pantry.savetools").disable()]])

    local unchanged = n.exec_lua([[
      require("pantry.savetools").sudo()
      return _G.sudo_prompts
    ]])
    r.file(folder, "note.txt", { "outside change" })
    n.exec_lua([[require("pantry.savetools").sudo()]])
    local before_restart = n.exec_lua("return _G.sudo_prompts")
    r.setup({ highlight = false, notify = false })
    n.exec_lua([[require("pantry.savetools").sudo()]])

    eq({ 1, 1, 1 }, { unchanged, before_restart, n.exec_lua("return _G.sudo_prompts") })
  end)

  t.it("disable removes the highlight of a reload", function()
    r.setup({})
    reloaded_file()
    local before = has_highlights()

    r.call("disable")

    eq({ true, false }, { before, has_highlights() })
  end)

  t.it("disable removes the highlight link that setup made", function()
    r.setup({})

    r.call("disable")

    eq({}, n.api.nvim_get_hl(0, { name = "PantryAutoreloadChange" }))
  end)

  t.it("disable keeps a highlight that you set", function()
    n.api.nvim_set_hl(0, "PantryAutoreloadChange", { link = "Visual" })
    r.setup({})

    r.call("disable")

    eq({ link = "Visual" }, n.api.nvim_get_hl(0, { name = "PantryAutoreloadChange" }))
  end)

  t.it("disable closes pending highlight timers", function()
    local timeout = 30000
    r.setup({ highlight = { timeout = timeout }, notify = false })
    n.exec_lua(
      [[
      local timeout = ...
      local defer = vim.defer_fn
      _G.highlight_timers = {}
      vim.defer_fn = function(callback, ms)
        local timer = defer(callback, ms)
        if ms == timeout then
          table.insert(_G.highlight_timers, timer)
        end
        return timer
      end
    ]],
      timeout
    )
    reloaded_file()
    reloaded_file()
    local has_pending_highlights = function()
      return n.exec_lua([[
        return vim.iter(_G.highlight_timers):any(function(timer)
          return not timer:is_closing()
        end)
      ]])
    end
    local before = has_pending_highlights()

    r.call("disable")

    eq({ true, false }, { before, has_pending_highlights() })
  end)
end)
