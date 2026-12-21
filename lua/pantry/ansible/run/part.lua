local events = require("pantry.ansible.core.events")
local health_lines = require("pantry.ansible.present.health")
local launch = require("pantry.ansible.core.launch")
local ledger = require("pantry.ansible.core.ledger")
local notices = require("pantry.ansible.present.notices")
local project = require("pantry.ansible.core.project")
local prompt = require("pantry.ansible.core.prompt")
local screen = require("pantry.ansible.core.screen")
local status = require("pantry.ansible.present.status")
local target = require("pantry.ansible.core.target")
local is_argv = require("pantry.validate").argv

local M = {}

local KEEP_FINISHED = 20
local FEED_GRACE = 2000

local SPEC =
  { "root", "kind", "path", "name", "hosts", "mode", "args", "files", "playbook", "remap", "narrowed", "snapshot" }

local spec_of = function(run)
  local spec = {}
  for _, field in ipairs(SPEC) do
    spec[field] = run[field]
  end
  return spec
end

M.new = function(deps)
  local part = { options = { "command" }, defaults = {}, actions = {}, api = {} }
  local config = {}
  local runs = {}
  local selected, group, view, watch
  local listeners = {}

  local emit = function(name, run)
    for _, listener in ipairs(listeners) do
      if listener[name] then
        listener[name](run)
      end
    end
  end

  part.api.status = function(width)
    return status.text(runs, selected, deps.now(), width)
  end

  local program = function(root)
    local command = config.command
    return project.playbook(type(command) == "string" and { command } or command, deps.facts(root))
  end

  local notify = function(message, level)
    deps.notify(notices.fit(message, deps.width()), level)
  end

  local saved = function()
    return vim.tbl_filter(function(record)
      return type(record) == "table" and type(record.started) == "number" and record.root ~= nil
    end, deps.store.read())
  end

  local remember = function(list)
    deps.store.write(ledger.merge(saved(), vim.tbl_map(ledger.record, list), KEEP_FINISHED))
  end

  local forget_playbook = function(run)
    if run.kind == "role" then
      deps.remove(run.playbook)
    end
    for path in pairs(run.files or {}) do
      deps.remove(path)
    end
  end

  local changed = function(run)
    run.terminal_only = not run.state.callback and (run.saw_play or run.code ~= nil)
    view.refresh()
    deps.redraw()
  end

  local finish = function(run)
    if run.result or run.code == nil or not run.fed then
      return
    end
    run.close_feed()
    run.exit = run.code
    run.duration = deps.now() - run.started
    run.result = run.stopping and "stopped" or (run.code == 0 and "done" or "failed")
    run.waiting = false
    forget_playbook(run)
    changed(run)
    notify(notices.ended(run))
    emit("finished", run)
    deps.later(deps.redraw, (status.LINGER + 1) * 1000)
    local shown = view.showing()
    local past = ledger.past(runs, KEEP_FINISHED, shown and shown.id)
    for _, old in ipairs(past) do
      deps.terminal.close(old.term)
    end
    runs = vim.tbl_filter(function(each)
      return not vim.tbl_contains(past, each)
    end, runs)
    remember(runs)
    view.refresh()
  end

  local exited = function(run, code)
    if not vim.tbl_contains(runs, run) then
      return
    end
    run.code = code
    if not run.state.callback then
      run.fed = true
    else
      deps.later(function()
        run.fed = true
        finish(run)
      end, FEED_GRACE)
    end
    finish(run)
  end

  local listen = function(run)
    local socket = deps.tempname()
    local close = deps.feed.listen(socket, {
      on_event = function(event)
        events.fold(run.state, event)
        changed(run)
      end,
      on_end = function()
        run.fed = true
        finish(run)
      end,
    })
    run.close_feed = close or function() end
    if close then
      return {
        PANTRY_ANSIBLE_SOCKET = socket,
        ANSIBLE_CALLBACK_PLUGINS = launch.callback_plugins(deps.callbacks, deps.ansible_config(run.root)),
        PYTHONDONTWRITEBYTECODE = "1",
      }
    end
  end

  local changed_since = function(spec)
    for _, place in ipairs(spec.snapshot and spec.remap or {}) do
      if deps.stamp(place.source) ~= spec.snapshot[place.source] then
        return place.source
      end
    end
  end

  local start = function(spec)
    if spec.narrowed and not spec.args then
      notify(notices.narrowed(spec), vim.log.levels.WARN)
      return
    end
    local unsaved = deps.save(project.unsaved(spec.root, deps.buffers()))
    if unsaved then
      notify(notices.unsaved(unsaved), vim.log.levels.WARN)
      return
    end
    local edited = changed_since(spec)
    if edited then
      notify(notices.edited(vim.fs.basename(edited)), vim.log.levels.WARN)
      return
    end
    local id = ledger.next_id(vim.list_extend(saved(), runs))
    local run = vim.tbl_extend("force", spec, { id = id, started = deps.now(), state = events.new() })
    if spec.remap and not spec.snapshot then
      run.snapshot = {}
      for _, place in ipairs(spec.remap) do
        run.snapshot[place.source] = deps.stamp(place.source)
      end
    end
    run.typed = deps.typing.count()
    run.playbook = spec.playbook or spec.path
    if spec.kind == "role" then
      run.playbook = launch.role_playbook_path(spec, id)
      deps.write_file(run.playbook, launch.role_playbook(spec, spec.hosts))
    end
    for path, lines in pairs(spec.files or {}) do
      deps.write_file(path, lines)
    end
    local argv = vim.list_extend(launch.argv(program(spec.root), run.playbook, spec.mode), spec.args or {})
    local term, problem = deps.terminal.start(argv, {
      cwd = spec.root,
      env = listen(run),
      on_exit = function(code)
        exited(run, code)
      end,
      on_output = function(lines)
        run.saw_play = run.saw_play or screen.shows_play(lines)
        if not run.watching then
          run.watching = true
          vim.schedule(function()
            run.watching = false
            watch(run)
          end)
        end
      end,
    })
    if not term then
      run.close_feed()
      forget_playbook(run)
      notify("ansible: " .. problem, vim.log.levels.ERROR)
      return
    end
    run.term = term
    if spec.typed then
      run.args = nil
    end
    runs[#runs + 1] = run
    remember(runs)
    view.refresh()
    deps.redraw()
    emit("started", run)
    return run
  end

  local stop = function(run)
    if run.result then
      return
    end
    if deps.confirm(("Stop #%d %s?"):format(run.id, run.name)) then
      run.stopping = true
      deps.terminal.interrupt(run.term)
      view.refresh()
    end
  end

  local show = function(run, pane)
    selected = run.id
    view.show(run, pane)
    emit("selected", run)
  end

  local view_key = function()
    for lhs, name in pairs(config.keys or {}) do
      if name == "view" then
        return lhs
      end
    end
    return ":Ansible view"
  end

  watch = function(run)
    if not vim.tbl_contains(runs, run) then
      return
    end
    local waiting = not run.result and screen.asks_password(deps.terminal.last_line(run.term))
    local showing = view.showing()
    local decision = prompt.decide({
      asks = waiting and not run.waiting,
      shown = showing == run and "this" or showing and "other" or nil,
      before_play = not events.task(run.state) and not run.saw_play,
      quiet = deps.typing.count() == run.typed and deps.idle(),
    })
    run.waiting = waiting
    changed(run)
    if decision == "open" then
      show(run)
    elseif decision == "notify" then
      notify(notices.waiting(run, view_key()), vim.log.levels.WARN)
    end
  end

  view = deps.view.new({
    now = deps.now,
    runs = function()
      return runs
    end,
    select = function(run)
      selected = run.id
      deps.redraw()
      emit("selected", run)
    end,
    toggles = function()
      local toggles = {}
      for lhs, name in pairs(config.keys or {}) do
        if name == "view" or name == "runs" then
          toggles[#toggles + 1] = lhs
        end
      end
      return toggles
    end,
    stop = stop,
    rerun = function(run)
      if not run.result then
        notify(notices.still_going(run), vim.log.levels.WARN)
        return
      end
      local again = start(spec_of(run))
      if again then
        show(again)
      end
    end,
  })

  local scope = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    local found = target.of({ path = path, type = vim.b[buf].yamlect_type, yamlect = deps.yamlect() })
    if found.problem then
      notify(notices.cannot_run(found.problem, vim.fs.basename(path)), vim.log.levels.WARN)
      return nil
    end
    return { root = deps.root(path), kind = found.kind, path = found.path, name = found.name }
  end

  local launch_from = function(buf, mode)
    local spec = scope(buf)
    if not spec then
      return
    end
    spec.mode = mode
    for _, listener in ipairs(listeners) do
      if listener.prepare then
        spec = listener.prepare(spec)
      end
      if not spec then
        return
      end
    end
    if spec.kind == "playbook" then
      start(spec)
      return
    end
    deps.ask(("Hosts for role %s: "):format(spec.name), function(hosts)
      if hosts and vim.trim(hosts) ~= "" then
        spec.hosts = vim.trim(hosts)
        start(spec)
      end
    end)
  end

  part.actions.run = {
    desc = "Run the playbook or role",
    run = function(buf)
      launch_from(buf, "run")
    end,
  }

  part.actions["dry-run"] = {
    desc = "Dry run the playbook or role with --check --diff",
    run = function(buf)
      launch_from(buf, "check")
    end,
  }

  part.actions["run-last"] = {
    desc = "Repeat the last run of the project",
    run = function(buf)
      local root = deps.root(vim.api.nvim_buf_get_name(buf))
      local last = ledger.last(runs, root)
      if not last then
        notify(notices.no_run(root), vim.log.levels.WARN)
        return
      end
      start(spec_of(last))
    end,
  }

  part.actions.stop = {
    desc = "Stop the current run",
    run = function()
      local run = ledger.current(runs, selected)
      if not run then
        notify("ansible: no run is going", vim.log.levels.WARN)
        return
      end
      stop(run)
    end,
  }

  part.actions.view = {
    desc = "Show or hide the run view",
    run = function()
      if view.showing() then
        view.hide()
        return
      end
      local run = ledger.current(runs, selected) or ledger.find(runs, selected) or ledger.order(runs)[1]
      if not run then
        notify("ansible: no run yet", vim.log.levels.WARN)
        return
      end
      show(run)
    end,
  }

  part.actions.runs = {
    desc = "Show the run view on its list of runs",
    run = function()
      local run = ledger.find(runs, selected) or ledger.order(runs)[1]
      if not run then
        notify("ansible: no run yet", vim.log.levels.WARN)
        return
      end
      show(run, "list")
    end,
  }

  part.runner = {
    start = start,
    scope = scope,
    listen = function(listener)
      listeners[#listeners + 1] = listener
    end,
    tool = function(root, name)
      return project.tool(program(root), name) or project.program(name, deps.facts(root))
    end,
  }

  part.validate = function(opts)
    vim.validate("pantry.ansible.command", opts.command, function(command)
      return command == nil or (type(command) == "string" and command ~= "") or is_argv(command)
    end, "a program name or a list of words")
  end

  local stop_all = function()
    local stopped = runs
    runs = {}
    for _, run in ipairs(stopped) do
      if not run.result then
        run.result, run.duration = "stopped", deps.now() - run.started
        forget_playbook(run)
        run.close_feed()
        deps.terminal.stop(run.term)
      end
    end
    if #stopped > 0 then
      remember(stopped)
    end
    return stopped
  end

  part.setup = function(next_config)
    config = next_config
    if #runs == 0 then
      runs = ledger.restore(deps.store.read())
    end
    deps.typing.start()
    group = vim.api.nvim_create_augroup("pantry.ansible.run", {})
    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = group,
      callback = function()
        stop_all()
      end,
    })
  end

  part.disable = function(carry)
    if group then
      vim.api.nvim_del_augroup_by_id(group)
      group = nil
    end
    deps.typing.stop()
    view.hide()
    if carry then
      return
    end
    for _, run in ipairs(stop_all()) do
      deps.terminal.close(run.term)
    end
    config, selected = {}, nil
  end

  part.health = function(report)
    local root = deps.root("")
    local argv = program(root)
    local facts = deps.facts(root)
    local managed = not config.command and (facts.uv_lock and "uv" or facts.venv and "venv") or nil
    local checked = managed and deps.approved(root)
    local lines = health_lines.lines({
      root = root,
      argv = argv,
      found = deps.executable(argv[1]),
      managed = managed,
      unchecked = managed and not checked,
      runnable = checked and deps.runnable(vim.fs.joinpath(root, ".venv", "bin", "ansible-playbook")),
      yamlect = deps.yamlect(),
    })
    for _, line in ipairs(lines) do
      report[line[1]](line[2])
    end
  end

  return part
end

return M
