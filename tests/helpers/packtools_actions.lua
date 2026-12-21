local M = {}

local fake_pack = require("tests.helpers.packtools_fake_pack")
local stored = require("tests.helpers.packtools_stored")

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
    last_update = stored(state, "last_update"),
    bisect = stored(state, "bisect"),
    locals = stored(state, "locals"),
    tried = stored(state, "tried"),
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
    updates = stored(state, "updates"),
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
