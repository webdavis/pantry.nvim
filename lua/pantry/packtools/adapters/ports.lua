local files = require("pantry.packtools.adapters.files")

return function(jar, session, progress_ms)
  return {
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
  }
end
