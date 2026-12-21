local M = {}

local fake_pack = function(installed)
  local pack = { calls = {}, after = {}, reverts = {} }
  pack.get = function(names, opts)
    pack.calls[#pack.calls + 1] = { "get", names, opts }
    local found = {}
    for name, plugin in vim.spairs(installed) do
      found[#found + 1] = {
        active = plugin.active or false,
        path = "/pack/" .. name,
        rev = plugin.lock,
        spec = { name = name, src = plugin.src },
      }
    end
    return found
  end
  pack.update = function(names, opts)
    pack.calls[#pack.calls + 1] = { "update", names, opts }
    for name, rev in pairs(pack.after) do
      installed[name].rev = rev
    end
    if pack.fail then
      error(pack.fail, 0)
    end
  end
  pack.del = function(names, opts)
    pack.calls[#pack.calls + 1] = { "del", names, opts }
    for _, name in ipairs(names) do
      installed[name] = nil
    end
    if pack.fail then
      error(pack.fail, 0)
    end
  end
  return pack
end

local make_sut = function(given)
  given = given or {}
  local records = require("pantry.packtools.core.records").new()
  for _, record in ipairs(given.records or {}) do
    records.add(record)
  end
  local installed = given.installed or {}
  local pack = fake_pack(installed)
  local state = {
    updates = given.updates or {},
    locals = given.locals or {},
    tried = given.tried or {},
    last_update = given.last_update or {},
    bisect = given.bisect or {},
  }
  local actions = require("pantry.packtools.core.actions").new({
    pack = pack,
    session = given.session or {},
    last_update = {
      read = function()
        return vim.deepcopy(state.last_update)
      end,
      write = function(names)
        state.last_update = names
      end,
    },
    bisect = {
      read = function()
        return vim.deepcopy(state.bisect)
      end,
      write = function(bisect)
        state.bisect = bisect
      end,
    },
    locals = {
      read = function()
        return vim.deepcopy(state.locals)
      end,
      write = function(chosen)
        state.locals = chosen
      end,
    },
    tried = {
      read = function()
        return vim.deepcopy(state.tried)
      end,
      write = function(tried)
        state.tried = tried
      end,
    },
    clone = function(_, name)
      if given.clone_fails then
        error(given.clone_fails, 0)
      end
      return "/try/" .. name
    end,
    use_path = function(path)
      pack.on_path = vim.list_extend(pack.on_path or {}, { path })
    end,
    nvim = "nvim",
    install_command = function(src)
      return "lua install(" .. src .. ")"
    end,
    temp_dir = function()
      return "/tmp/t"
    end,
    has_screen = function()
      return given.screen == true
    end,
    open_terminal = function(run, closed)
      pack.terminals = vim.list_extend(pack.terminals or {}, { run })
      pack.close_terminal = closed
    end,
    remove_dir = function(path)
      pack.removed = vim.list_extend(pack.removed or {}, { path })
    end,
    update_check = {
      read = function()
        return given.update_check or {}
      end,
    },
    load = function(name, extras)
      pack.loaded = vim.list_extend(pack.loaded or {}, { name })
      local load = (given.loads or {})[name] or { code = 0, stderr = "" }
      return type(load) == "function" and load(extras or {}) or load
    end,
    modules = function()
      return given.modules or {}
    end,
    setup_files = function()
      return given.setup_files
    end,
    setup_ignore = given.setup_ignore,
    last_loaded = {
      read = function()
        return given.last_loaded or {}
      end,
    },
    bytes = function(path)
      return (given.bytes or {})[path] or 0
    end,
    wait_days = given.wait_days,
    now = function()
      return given.now
    end,
    commits = function()
      return given.commits or {}
    end,
    updates = {
      read = function()
        return state.updates
      end,
      write = function(updates)
        state.updates = updates
      end,
    },
    revert = function(name, rev)
      if (given.revert_fails or {})[name] then
        error(given.revert_fails[name], 0)
      end
      pack.reverts[#pack.reverts + 1] = { name, rev }
      installed[name].rev = rev
    end,
    heads = function(paths)
      pack.heads = (pack.heads or 0) + 1
      local heads = {}
      for _, path in ipairs(paths) do
        local plugin = installed[path:match("[^/]+$")]
        heads[path] = plugin and plugin.rev
      end
      return heads
    end,
    records = records,
    entries = function()
      return given.entries or {}
    end,
    problems = function()
      return given.problems or {}
    end,
    log = function()
      return given.log or {}
    end,
    lock = function()
      return given.lock or {}
    end,
    exists = function(path)
      local plugin = installed[path:match("^/pack/(.+)$") or ""]
      return vim.tbl_contains(given.folders or {}, path) or (plugin ~= nil and not plugin.deleted)
    end,
  })
  return actions, pack, state
end

M.make_sut = make_sut
M.oil = { name = "oil", src = "https://github.com/stevearc/oil.nvim", version = "v2", when = "startup" }

return M
