local output = require("pantry.ansible.project.core.output")
local messages = require("pantry.ansible.project.present.messages")
local project = require("pantry.ansible.core.project")

local M = {}

local TIMEOUT = 120000

M.new = function(deps)
  local ask = {}
  local cache = {}
  local running = {}

  local env = function()
    return {
      ANSIBLE_VAULT_PASSWORD_FILE = deps.no_vault,
      ANSIBLE_VAULT_IDENTITY_LIST = "pantry@" .. deps.no_vault,
      ANSIBLE_ASK_VAULT_PASS = "False",
      ANSIBLE_VARS_ENABLED = "pantry_vars",
      ANSIBLE_VARS_PLUGINS = deps.vars_plugins,
      ANSIBLE_ASK_PASS = "False",
      ANSIBLE_BECOME_ASK_PASS = "False",
      ANSIBLE_NOCOLOR = "1",
      ANSIBLE_FORCE_COLOR = "0",
      ANSIBLE_LOG_PATH = "/dev/null",
      ANSIBLE_RETRY_FILES_ENABLED = "False",
      ANSIBLE_STDOUT_CALLBACK = "ansible.builtin.minimal",
      ANSIBLE_CALLBACK_RESULT_FORMAT = "json",
      ANSIBLE_LOAD_CALLBACK_PLUGINS = "True",
      ANSIBLE_CALLBACKS_ENABLED = "ansible.builtin.minimal",
      ANSIBLE_CACHE_PLUGIN = "memory",
      PYTHONWARNINGS = "ignore",
      PYTHONDONTWRITEBYTECODE = "1",
    }
  end

  local finish = function(root, key, entry, result)
    if result.ok and cache[root] and cache[root][key] == entry then
      entry.result = result
    elseif cache[root] and cache[root][key] == entry then
      cache[root][key] = nil
    end
    for _, done in ipairs(entry.waiting) do
      done(result)
    end
  end

  ask.cached = function(root, key)
    local entry = cache[root] and cache[root][key]
    return entry and entry.result
  end

  ask.run = function(request, done)
    local root, key = request.root, request.key
    cache[root] = cache[root] or {}
    local entry = cache[root][key]
    if entry and entry.result then
      return done(entry.result)
    elseif entry then
      table.insert(entry.waiting, done)
      return
    end
    entry = { waiting = { done } }
    cache[root][key] = entry
    local program, missing = project.query(request.tool, deps.facts(root)), messages.NO_ENVIRONMENT
    if not deps.approved(root) then
      program, missing = deps.own(request.tool, root), messages.untrusted(request.tool)
    end
    if not program then
      finish(root, key, entry, { ok = false, problem = missing })
      return
    end
    local argv = vim.list_extend(program, request.args)
    local process
    local started, problem = pcall(request.prepare or function() end)
    if started then
      started, problem = pcall(vim.system, argv, {
        cwd = request.cwd or root,
        env = vim.tbl_extend("force", env(), request.env or {}),
        text = true,
        timeout = TIMEOUT,
      }, function(out)
        vim.schedule(function()
          if not running[process] then
            return
          end
          running[process] = nil
          if request.cleanup then
            request.cleanup()
          end
          local problem = out.code ~= 0 and output.problem(out.stderr, out.code) or nil
          finish(root, key, entry, request.parse(out.stdout, problem))
        end)
      end)
    end
    if not started then
      if request.cleanup then
        request.cleanup()
      end
      finish(root, key, entry, { ok = false, problem = tostring(problem):gsub("^.-: ", "") })
      return
    end
    process = problem
    running[process] = request
  end

  ask.forget = function(root)
    for key in pairs(cache[root] or {}) do
      if not vim.startswith(key, "doc ") then
        cache[root][key] = nil
      end
    end
  end

  ask.stop = function()
    for process, request in pairs(running) do
      process:kill("sigterm")
      if request.cleanup then
        request.cleanup()
      end
    end
    running = {}
    cache = {}
  end

  return ask
end

return M
