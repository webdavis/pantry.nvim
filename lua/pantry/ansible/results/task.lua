local options_core = require("pantry.ansible.results.core.options")
local present = require("pantry.ansible.results.present.tasks")
local results = require("pantry.ansible.results.core.results")
local tasks = require("pantry.ansible.results.core.tasks")

local M = {}

M.new = function(deps)
  local clean = function(spec)
    for _, dir in ipairs({ vim.fs.dirname(spec.path), vim.fs.dirname(spec.playbook) }) do
      for _, name in ipairs(tasks.stale(deps.names(dir), deps.alive)) do
        deps.remove(vim.fs.joinpath(dir, name))
      end
    end
  end

  return function(target, source, open_form)
    local in_tasks = source.type == "ansible.tasks" and vim.startswith(source.path, target.path .. "/tasks/")
    local kind = target.kind == "playbook" and "playbook" or in_tasks and "tasks" or nil
    if not kind then
      deps.notify(present.problem("not_tasks"), vim.log.levels.WARN)
      return
    end
    if kind == "tasks" and tasks.depends(deps.lines(vim.fs.joinpath(target.path, "meta", "main.yml"))) then
      deps.notify(present.depends(target.name), vim.log.levels.WARN)
      return
    end
    local picked, problem = tasks.pick(source.lines, source.from, source.to, kind)
    if not picked then
      deps.notify(present.problem(problem), vim.log.levels.WARN)
      return
    end
    local options = deps.remember.get(target)
    if options_core.missing(options) then
      open_form(target)
      return
    end
    local float = deps.float.open()
    deps.pick(float, {
      root = target.root,
      source = results.relative(target.root, source.path),
      marked = options.limit,
      required = true,
      done = function(hosts)
        float.close()
        local spec = tasks.spec({
          target = target,
          source = source,
          kind = kind,
          picked = picked,
          options = options,
          hosts = hosts,
          file = (".pantry-task-%s.yml"):format(deps.unique()),
          name = present.name(vim.fs.basename(source.path), #picked.items),
        })
        clean(spec)
        deps.start(spec)
      end,
      cancel = function()
        float.close()
      end,
    })
  end
end

return M
