local config = require("pantry.packtools.config")
local events = require("pantry.packtools.adapters.events")
local files = require("pantry.packtools.adapters.files")
local keymap = require("pantry.packtools.adapters.keymap")
local loading = require("pantry.packtools.core.loading")
local moment = require("pantry.packtools.adapters.moment")
local notice = require("pantry.packtools.adapters.notice").new()
local pack = require("pantry.packtools.adapters.pack")
local packadd = require("pantry.packtools.adapters.packadd")
local replay = require("pantry.packtools.adapters.replay")
local searcher = require("pantry.packtools.adapters.searcher")
local session = {}

local M = {}

local enabled = false

local jar = loading.new({
  notice = notice,
  pack = pack.new(vim.pack),
  packadd = packadd.load,
  detect = packadd.detect,
  autocmds = replay,
  clock = vim.uv.hrtime,
  searcher = searcher.new(),
  events = events,
  moment = moment,
  holds = files.holds,
  on_path = files.on_path,
  map = keymap.map,
  unmap = keymap.unmap,
  deferred = keymap.deferred,
  forget = keymap.forget,
  pending = keymap.pending,
  commands = require("pantry.packtools.adapters.commands"),
  changes = {
    listen = function(on, busy)
      require("pantry.packtools.adapters.changes").listen(on, busy)
    end,
    stop = function()
      local changes = package.loaded["pantry.packtools.adapters.changes"]
      if changes then
        changes.stop()
      end
    end,
  },
  later = function(run)
    require("pantry.packtools.adapters.build").after_init(run)
  end,
  build = function(...)
    require("pantry.packtools.adapters.build").run(...)
  end,
  succeeded = function(...)
    require("pantry.packtools.adapters.built").succeeded(...)
  end,
})

M.setup = function(opts)
  local options = config.resolve(opts)
  session.wait_days = options.wait_days
  session.setup_dir = options.setup_dir
  session.setup_ignore = options.setup_ignore
  require("pantry.packtools.adapters.tried").remove_stale_and_load_kept(options.plugins or {})
  local chosen = require("pantry.packtools.adapters.locals").read()
  local plugins, missing = require("pantry.packtools.core.locals").apply(options.plugins or {}, chosen, files.exists)
  session.missing_locals = missing
  notice.problems(missing)
  jar.start(plugins)
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("pantry.packtools.last_loaded", {}),
    callback = function()
      require("pantry.packtools.adapters.last_loaded").remember(jar.records.slowest(), os.time())
    end,
  })
  require("pantry.packtools.adapters.update_check").after_first_screen(vim.F.if_nil(options.check_updates, "daily"))
  enabled = true
end

M.disable = function()
  jar.stop()
  pcall(vim.api.nvim_del_augroup_by_name, "pantry.packtools.last_loaded")
  require("pantry.packtools.adapters.update_check").stop()
  enabled = false
end

M.load = jar.load

local actions_with = function(progress_ms)
  return require("pantry.packtools.core.actions").new({
    pack = vim.pack,
    locals = require("pantry.packtools.adapters.locals"),
    tried = require("pantry.packtools.adapters.tried"),
    clone = require("pantry.packtools.adapters.tried").clone,
    use_path = require("pantry.packtools.adapters.tried").use_path,
    nvim = require("pantry.packtools.adapters.clean_run").nvim,
    temp_dir = require("pantry.packtools.adapters.clean_run").temp_dir,
    has_screen = require("pantry.packtools.adapters.clean_run").has_screen,
    open_terminal = require("pantry.packtools.adapters.clean_run").open_terminal,
    remove_dir = require("pantry.packtools.adapters.clean_run").remove_dir,
    install_command = require("pantry.packtools.adapters.clean_run").install_command,
    update_check = require("pantry.packtools.adapters.update_check"),
    session = session,
    wait_days = session.wait_days,
    setup_files = function()
      return require("pantry.packtools.adapters.setup_files")(session.setup_dir)
    end,
    setup_ignore = session.setup_ignore,
    commits = require("pantry.packtools.adapters.commits"),
    now = os.time,
    updates = require("pantry.packtools.adapters.state_file")("updates"),
    last_update = require("pantry.packtools.adapters.state_file")("last_update"),
    bisect = require("pantry.packtools.adapters.state_file")("bisect"),
    revert = require("pantry.packtools.adapters.revert"),
    load = require("pantry.packtools.adapters.load").load,
    modules = require("pantry.packtools.adapters.load").modules,
    heads = require("pantry.packtools.adapters.heads"),
    bytes = require("pantry.packtools.adapters.bytes"),
    last_loaded = require("pantry.packtools.adapters.last_loaded"),
    records = jar.records,
    entries = jar.entries,
    problems = function()
      return vim.list_extend(vim.list_extend({}, session.missing_locals or {}), jar.problems())
    end,
    builds = jar.builds,
    settle = function(busy)
      require("pantry.packtools.adapters.settle")(busy, jar.builds.rows, progress_ms)
    end,
    exists = files.exists,
    succeeded = require("pantry.packtools.adapters.built").read,
    lock = require("pantry.packtools.adapters.lock"),
    log = function()
      local log = require("pantry.packtools.adapters.log")
      return log.lines(log.path())
    end,
  })
end

M.actions = function()
  return actions_with()
end

M.json = function(name, opts, dir)
  local cli = require("pantry.packtools.adapters.cli")
  local plugin = type(opts) ~= "table" and opts or nil
  local seconds = type(opts) == "table" and opts.progress_seconds or nil
  cli.exit(cli.print(actions_with(seconds and seconds * 1000), name, cli.stdout, plugin, dir))
end

M.updates_count = function()
  return actions_with().updates_count()
end

M.is_enabled = function()
  return enabled
end

return M
