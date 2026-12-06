local buffer_text = require("pantry.yamlect.buffer_text")
local builtin = require("pantry.yamlect.builtin")
local catalog = require("pantry.yamlect.catalog")
local command = require("pantry.yamlect.command")
local comment = require("pantry.yamlect.comment")
local config = require("pantry.yamlect.config")
local decision = require("pantry.yamlect.decision")
local explanation = require("pantry.yamlect.explanation")
local file = require("pantry.yamlect.file")
local health = require("pantry.yamlect.health")
local hook = require("pantry.yamlect.hook")
local loader = require("pantry.yamlect.loader")
local ownership = require("pantry.yamlect.ownership")
local project_editor = require("pantry.yamlect.project_editor")
local project_path = require("pantry.yamlect.project_path")
local project_prompt = require("pantry.yamlect.project_prompt")
local project_rules = require("pantry.yamlect.project_rules")
local project_text = require("pantry.yamlect.project_text")
local rules = require("pantry.yamlect.rules")
local schema_lsp = require("pantry.yamlect.schema_lsp")
local session = require("pantry.yamlect.session")
local trust = require("pantry.yamlect.trust")
local trust_file = require("pantry.yamlect.trust_file")
local watch = require("pantry.yamlect.watch")

local M = {}
local active
local detach
local command_owner
local sent_schema
local prompted_roots = {}

M.is_enabled = function()
  return active ~= nil
end

M.health = function()
  health.new({
    api = vim.api,
    fn = vim.fn,
    health = vim.health,
    project = explanation.project,
    problem = explanation.problem,
  })(active)
end

local function uninstall(keep_buffers)
  local remove = detach
  active, detach, command_owner = nil, nil, nil
  sent_schema = nil
  if remove then
    return remove(keep_buffers)
  end
end

M.disable = function()
  uninstall()
end

local function rechecker(current)
  return function(bufs)
    if type(bufs) == "number" then
      current.redetect(bufs)
      return
    end
    for _, buf in ipairs(bufs) do
      current.redetect(buf)
    end
  end
end

local function buffer_number(buf)
  return (not buf or buf == 0) and vim.api.nvim_get_current_buf() or buf
end

M.explain = function(buf)
  buf = buffer_number(buf)
  local applied = active and active.get(buf)
  local schema = applied and sent_schema(buf)
  vim.notify(explanation.format(applied, schema), vim.log.levels.INFO)
  return applied and vim.deepcopy(applied)
end

M.set = function(buf, name)
  local current = assert(active, "yamlect is disabled")
  buf = buffer_number(buf)
  if name == nil then
    return command.pick(vim.ui.select, current, buf)
  end
  return current.set(buf, name)
end

M.reset = function(buf)
  return assert(active, "yamlect is disabled").reset(buffer_number(buf))
end

M.trust = function(buf)
  return assert(active, "yamlect is disabled").project_editor.trust(buffer_number(buf))
end

M.deny = function(buf)
  return assert(active, "yamlect is disabled").project_editor.deny(buffer_number(buf))
end

M.setup = function(opts)
  local configure = config.new({ new_catalog = catalog.new, compile_rules = rules.compile, fs = vim.fs, uv = vim.uv })
  local cfg = configure(opts)
  command.assert_available(vim.api, command_owner)
  local decide = decision.new({
    catalog = cfg.catalog,
    read_comment = comment.read,
    match_rules = rules.match,
    detect_builtin = builtin.detect,
  })
  local read_file = file.new({
    fs = vim.fs,
    stat = vim.uv.fs_stat,
    read_lines = vim.api.nvim_buf_get_lines,
    header_line = comment.is_header,
  })
  local locate_project = project_path.new({ fs = vim.fs, realpath = vim.uv.fs_realpath })
  local function find_project(path, facts)
    return locate_project(path, (facts or read_file(path)).root)
  end
  local read_disk = project_text.new(vim.uv)
  local store_file = trust_file.new(vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "yamlect-trust.json"))
  local store = trust.new({ read = store_file.read, write = store_file.write, trusted_folders = cfg.trusted_folders })
  local project = project_rules.new({
    store = store,
    catalog = cfg.catalog,
    read = read_disk,
    load = loader.load,
    compile = rules.compile,
    notice = explanation.notice,
  })
  local state, named_buffers, sent = uninstall(true)
  local current
  local schemas = schema_lsp.new({
    api = vim.api,
    lsp = vim.lsp,
    schedule = vim.schedule,
    uri_from_bufnr = vim.uri_from_bufnr,
    empty_dict = vim.empty_dict,
    sent = sent,
    get_decision = function(buf)
      return current.get(buf)
    end,
  })
  current = session.new({
    state = state,
    api = vim.api,
    new_ownership = function()
      return ownership.new(vim.api, vim.b, vim.bo)
    end,
    is_yaml = hook.is_yaml,
    catalog = cfg.catalog,
    changed = schemas.refresh,
    decide = function(path, buf, override)
      local facts = read_file(path, buf)
      local found = facts.lines and vim.bo[buf].buftype == "" and find_project(path, facts) or nil
      local compiled, status, problems = project.get(found)
      return decide(facts, {
        override = override,
        user = cfg.rules,
        project = compiled,
        project_info = { path = found and found.path, state = status },
        project_problems = problems,
        rule_file = found and { path = found.relative, root = found.root, lines = facts.lines },
      })
    end,
  })
  local decide_again = rechecker(current)
  current.project_editor = project_editor.new({
    api = vim.api,
    bo = vim.bo,
    fs = vim.fs,
    realpath = vim.uv.fs_realpath,
    find_project = find_project,
    read_buffer = buffer_text.new(vim.api, vim.bo, vim.iconv),
    read_disk = read_disk,
    store = store,
    rules_name = project_path.name,
    knows = project.knows,
    status = project.status,
    is_yaml = hook.is_yaml,
    applied = current.get,
    decide_again = decide_again,
    notify = vim.notify,
  })
  current.prompt = project_prompt.new({
    api = vim.api,
    bo = vim.bo,
    fn = vim.fn,
    asked = prompted_roots,
    applied = current.get,
    stat = vim.uv.fs_stat,
    realpath = vim.uv.fs_realpath,
    status = project.status,
    project_at = current.project_editor.project_at,
    deny = current.project_editor.deny_project,
    view = function(root)
      vim.cmd.sview(vim.fn.fnameescape(vim.fs.joinpath(root, project_path.name)))
    end,
  })
  local uncommand, owner = command.new(vim.api, {
    deny = { run = M.deny },
    explain = { run = M.explain },
    set = {
      run = function(name)
        M.set(nil, name)
      end,
      complete = cfg.catalog.names,
    },
    reset = { run = M.reset },
    trust = { run = M.trust },
  })
  local unhook = hook.new(vim.filetype, current.detect)
  local unwatch = watch.new(vim.api, current, decide_again)
  active, command_owner = current, owner
  sent_schema = schemas.for_buffer
  detach = function(keep_buffers)
    uncommand()
    unhook()
    unwatch()
    local last_sent = schemas.disable(keep_buffers)
    local buffer_state, buffers = current.disable(keep_buffers)
    return buffer_state, buffers, last_sent
  end
  if named_buffers then
    decide_again(named_buffers)
  end
end

return M
