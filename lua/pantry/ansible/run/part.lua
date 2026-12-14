local health_lines = require("pantry.ansible.present.health")
local launch = require("pantry.ansible.core.launch")
local ledger = require("pantry.ansible.core.ledger")
local notices = require("pantry.ansible.present.notices")
local project = require("pantry.ansible.core.project")
local target = require("pantry.ansible.core.target")
local is_argv = require("pantry.validate").argv

local M = {}

M.new = function(deps)
  local part = { options = { "command" }, defaults = {}, actions = {}, api = {} }
  local config = {}
  local runs = {}
  local selected, group

  local program = function(root)
    local command = config.command
    return project.playbook(type(command) == "string" and { command } or command, deps.facts(root))
  end

  local forget_playbook = function(run)
    if run.kind == "role" then
      deps.remove(run.playbook)
    end
  end

  local finish = function(run, code)
    if not vim.tbl_contains(runs, run) then
      return
    end
    run.exit = code
    run.duration = deps.now() - run.started
    run.result = run.stopping and "stopped" or (code == 0 and "done" or "failed")
    forget_playbook(run)
    deps.notify(notices.ended(run))
  end

  local start = function(spec)
    local unsaved = deps.save(project.unsaved(spec.root, deps.buffers()))
    if unsaved then
      deps.notify(notices.unsaved(unsaved), vim.log.levels.WARN)
      return
    end
    local id = ledger.next_id(runs)
    local run = vim.tbl_extend("force", spec, { id = id, started = deps.now() })
    run.playbook = spec.path
    if spec.kind == "role" then
      run.playbook = launch.role_playbook_path(spec, id)
      deps.write_file(run.playbook, launch.role_playbook(spec, spec.hosts))
    end
    local argv = launch.argv(program(spec.root), run.playbook, spec.mode)
    local term, problem = deps.terminal.start(argv, {
      cwd = spec.root,
      on_exit = function(code)
        finish(run, code)
      end,
    })
    if not term then
      forget_playbook(run)
      deps.notify("ansible: " .. problem, vim.log.levels.ERROR)
      return
    end
    run.term = term
    runs[#runs + 1] = run
  end

  local launch_from = function(buf, mode)
    local path = vim.api.nvim_buf_get_name(buf)
    local found = target.of({ path = path, type = vim.b[buf].yamlect_type, yamlect = deps.yamlect() })
    if found.problem then
      deps.notify(notices.cannot_run(found.problem, vim.fs.basename(path)), vim.log.levels.WARN)
      return
    end
    local spec = { root = deps.root(path), kind = found.kind, path = found.path, name = found.name, mode = mode }
    if found.kind == "playbook" then
      start(spec)
      return
    end
    deps.ask(("Hosts for role %s: "):format(found.name), function(hosts)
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
        deps.notify(notices.no_run(root), vim.log.levels.WARN)
        return
      end
      start({
        root = last.root,
        kind = last.kind,
        path = last.path,
        name = last.name,
        hosts = last.hosts,
        mode = last.mode,
      })
    end,
  }

  part.validate = function(opts)
    vim.validate("pantry.ansible.command", opts.command, function(command)
      return command == nil or (type(command) == "string" and command ~= "") or is_argv(command)
    end, "a program name or a list of words")
  end

  part.actions.stop = {
    desc = "Stop the current run",
    run = function()
      local run = ledger.current(runs, selected)
      if not run then
        deps.notify("ansible: no run is going", vim.log.levels.WARN)
      elseif deps.confirm(("Stop #%d %s?"):format(run.id, run.name)) then
        run.stopping = true
        deps.terminal.interrupt(run.term)
      end
    end,
  }

  local stop_all = function()
    local stopped = runs
    runs = {}
    for _, run in ipairs(stopped) do
      if not run.result then
        forget_playbook(run)
        deps.terminal.stop(run.term)
      end
    end
    return stopped
  end

  part.setup = function(next_config)
    config = next_config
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
    if carry then
      return
    end
    for _, run in ipairs(stop_all()) do
      deps.terminal.close(run.term)
    end
    config = {}
  end

  part.health = function(report)
    local root = deps.root("")
    local argv = program(root)
    local facts = deps.facts(root)
    local managed = not config.command and (facts.uv_lock and "uv" or facts.venv and "venv") or nil
    local lines = health_lines.lines({
      root = root,
      argv = argv,
      found = deps.executable(argv[1]),
      managed = managed,
      runnable = managed and deps.runnable(vim.fs.joinpath(root, ".venv", "bin", "ansible-playbook")),
      yamlect = deps.yamlect(),
    })
    for _, line in ipairs(lines) do
      report[line[1]](line[2])
    end
  end

  return part
end

return M
