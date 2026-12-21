return function(on_path)
  local seen = { steps = {}, armed = {}, detected = {}, mapped = {}, commands = {} }
  local step = function(name)
    return function(value)
      seen.steps[#seen.steps + 1] = { name, value }
    end
  end
  local ports = {
    notice = { problems = step("problems"), problem = step("problem"), progress = step("progress") },
    pack = {
      add = function(entries)
        step("add")(vim.tbl_map(function(entry)
          return entry.name
        end, entries))
        return seen.install_failures or {}
      end,
    },
    packadd = function(entry)
      step("packadd")(entry.name)
    end,
    detect = function(entry)
      seen.detected[#seen.detected + 1] = entry.name
    end,
    on_path = function()
      return on_path or {}
    end,
    map = function(mapping)
      seen.mapped[#seen.mapped + 1] = mapping
    end,
    unmap = step("unmap"),
    deferred = function(name, run)
      seen.deferred = run
      return "<run " .. name .. ">"
    end,
    forget = step("forget"),
    pending = function()
      return "n", 3, "a", ""
    end,
    commands = {
      add = function(name, on)
        seen.commands[name] = on
        step("commands.add")(name)
        return name
      end,
      remove = step("commands.remove"),
      exists = function(name)
        return (seen.defined or {})[name] == true
      end,
    },
    autocmds = {
      groups = function()
        return {}
      end,
      buffers = function()
        return {}
      end,
      replay = function() end,
      settle = function() end,
      settle_after = function()
        return function() end
      end,
    },
    clock = function()
      return 0
    end,
    searcher = {
      add = function(find)
        seen.find = find
        step("searcher.add")()
      end,
      remove = step("searcher.remove"),
    },
    events = {
      once = function(when, run)
        seen.armed[#seen.armed + 1] = run
        step("events.once")(when.pattern)
      end,
      clear = step("events.clear"),
    },
    moment = {
      arm = function(run)
        seen.late = run
        seen.moment = function()
          run(function(next)
            next()
          end)
        end
        step("moment.arm")()
      end,
      stop = step("moment.stop"),
    },
    holds = function(entry, path)
      return path == "lua/" .. entry.name .. "/"
    end,
    changes = {
      listen = function(on)
        seen.changed = on
        step("changes.listen")()
      end,
      stop = function() end,
    },
    later = function(run)
      run()
    end,
    build = function(build, plugin, done)
      step("build")(plugin)
      done({ code = 0, output = "" })
    end,
    succeeded = function(_, path)
      step("succeeded")(path)
    end,
  }
  return require("pantry.packtools.core.loading").new(ports), seen
end
