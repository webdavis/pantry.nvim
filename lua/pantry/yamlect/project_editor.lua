local project_path = require("pantry.yamlect.project_path")

local M = {}

M.new = function(deps)
  local api, canonical, fs = deps.api, deps.canonical, deps.fs

  local function project_at(buf)
    if api.nvim_buf_is_loaded(buf) and deps.bo[buf].buftype == "" then
      local path = api.nvim_buf_get_name(buf)
      if path ~= "" then
        return deps.find_project(path)
      end
    end
  end

  local function recheck(project)
    local root = canonical(project.root) or project.root
    local buffers = {}
    for _, buf in ipairs(api.nvim_list_bufs()) do
      if api.nvim_buf_is_loaded(buf) and deps.bo[buf].buftype == "" then
        local path = api.nvim_buf_get_name(buf)
        if deps.is_yaml(path) then
          local dir = fs.dirname(path)
          dir = canonical(dir) or dir
          local applied = deps.applied(buf)
          local previous = applied and applied.project
          if project_path.is_under(dir, root) or (previous and previous.path == project.path) then
            buffers[#buffers + 1] = buf
          end
        end
      end
    end
    deps.decide_again(buffers)
  end

  local function buffer_text(buf)
    local text, problem = deps.read_buffer(buf)
    return text, problem, deps.bo[buf].modified
  end

  local function rules_text(path, preferred)
    if canonical(api.nvim_buf_get_name(preferred)) == path then
      return buffer_text(preferred)
    end
    for _, buf in ipairs(api.nvim_list_bufs()) do
      if
        api.nvim_buf_is_loaded(buf)
        and deps.bo[buf].buftype == ""
        and canonical(api.nvim_buf_get_name(buf)) == path
      then
        return buffer_text(buf)
      end
    end
    return deps.read_disk(path)
  end

  local function change(project, action, buf)
    if not project then
      deps.notify("yamlect: no project rules file", vim.log.levels.WARN)
      return
    end
    local problem = project.problem
    local saved, modified
    if not problem then
      if action == "deny" then
        saved, problem = deps.store.deny(project.path)
      else
        local text
        text, problem, modified = rules_text(project.path, buf)
        if text then
          saved, problem = deps.store.trust(project.path, text)
        end
      end
    end
    if not saved then
      deps.notify("yamlect: could not " .. action .. " project rules: " .. problem, vim.log.levels.WARN)
      return
    end
    recheck(project)
    local path = vim.fn.strtrans(project.path)
    local message
    if action == "deny" then
      message = "denied " .. path .. ". Undo with :Yamlect trust"
    elseif modified then
      message = "trusted buffer text for " .. path .. "; it takes effect once written"
    else
      message = "trusted " .. path
    end
    deps.notify("yamlect: " .. message, vim.log.levels.INFO)
    return true
  end

  local function saved(buf)
    local name = api.nvim_buf_get_name(buf)
    local project = fs.basename(name) == deps.rules_name and project_at(buf)
    if project then
      recheck(project)
    end
  end

  return {
    trust = function(buf)
      return change(project_at(buf), "trust", buf)
    end,
    deny = function(buf)
      return change(project_at(buf), "deny")
    end,
    saved = saved,
    project_at = project_at,
    info = function(buf)
      local project = project_at(buf)
      local state, problems = deps.inspect(project)
      return {
        project = { path = project and project.path, state = state },
        problems = problems or {},
      }
    end,
    deny_project = function(project)
      return change(project, "deny")
    end,
  }
end

return M
