local catalog = require("pantry.yamlect.catalog")
local command = require("pantry.yamlect.command")
local comment = require("pantry.yamlect.comment")
local config = require("pantry.yamlect.config")
local decision = require("pantry.yamlect.decision")
local explanation = require("pantry.yamlect.explanation")
local file = require("pantry.yamlect.file")
local health = require("pantry.yamlect.health")
local hook = require("pantry.yamlect.hook")
local ownership = require("pantry.yamlect.ownership")
local project_runtime = require("pantry.yamlect.project_runtime")
local rules = require("pantry.yamlect.rules")
local schema_lsp = require("pantry.yamlect.schema_lsp")
local session = require("pantry.yamlect.session")
local watch = require("pantry.yamlect.watch")

local M = {}
local active
local editor
local missing_trusted_folders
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
    missing_trusted_folders = missing_trusted_folders,
    display = vim.fn.strtrans,
  })(active and active.get, editor and editor.info)
end

local function uninstall(keep_buffers)
  local remove = detach
  active, detach, command_owner = nil, nil, nil
  editor, missing_trusted_folders = nil, nil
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
  return assert(editor, "yamlect is disabled").trust(buffer_number(buf))
end

M.deny = function(buf)
  return assert(editor, "yamlect is disabled").deny(buffer_number(buf))
end

M.setup = function(opts)
  local configure = config.new({ new_catalog = catalog.new, compile_rules = rules.compile, fs = vim.fs, uv = vim.uv })
  local cfg = configure(opts)
  command.assert_available(vim.api, command_owner)
  local decide = decision.new({
    catalog = cfg.catalog,
    read_comment = comment.read,
    match_rules = rules.match,
    detect_builtin = function(...)
      return require("pantry.yamlect.builtin").detect(...)
    end,
  })
  local read_file = file.new({
    fs = vim.fs,
    stat = vim.uv.fs_stat,
    read_lines = vim.api.nvim_buf_get_lines,
    header_line = comment.is_header,
  })
  local project = project_runtime.new(vim, cfg, read_file, decide)
  local state, named_buffers, sent = uninstall(true)
  local current
  local schemas = schema_lsp.new({
    api = vim.api,
    lsp = setmetatable({}, {
      __index = function(_, key)
        return vim.lsp[key]
      end,
    }),
    schedule = vim.schedule,
    uri_from_bufnr = vim.fn.has("nvim-0.13") == 1 and vim.uri.from_buf or vim.uri_from_bufnr,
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
    own_filetype = function(buf)
      return (vim.filetype.match({ buf = buf }))
    end,
    catalog = cfg.catalog,
    changed = schemas.refresh,
    decide = project.decide,
  })
  local decide_again = rechecker(current)
  local project_editor, prompt = project.new_editor(current.get, decide_again, prompted_roots)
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
  local unwatch = watch.new(vim.api, current, decide_again, project_editor, prompt)
  active, command_owner = current, owner
  editor, missing_trusted_folders = project_editor, cfg.missing_trusted_folders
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
