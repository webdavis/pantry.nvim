local evaluate = require("pantry.ansible.project.core.evaluate")
local inventory = require("pantry.ansible.project.core.inventory")
local output = require("pantry.ansible.project.core.output")

local M = {}

local json = function(stdout, problem)
  if problem then
    return { ok = false, problem = problem }
  end
  local decoded = output.decode(stdout)
  return { ok = decoded ~= nil, value = decoded, problem = "Ansible gave no answer." }
end

local lines = function(parse)
  return function(stdout, problem)
    if problem then
      return { ok = false, problem = problem }
    end
    return { ok = true, value = parse(vim.split(stdout or "", "\n")) }
  end
end

M.new = function(deps)
  local inspect = {}
  local count = 0

  inspect.docs = function(root, what, done)
    local args = what.kind == "keyword" and { "-j", "-t", "keyword", what.name } or { "-j", what.name }
    deps.ask.run({
      root = root,
      key = ("doc %s %s"):format(what.kind, what.name),
      tool = "ansible-doc",
      args = args,
      cwd = deps.quiet,
      env = { ANSIBLE_CONFIG = vim.fs.joinpath(deps.quiet, "ansible.cfg") },
      parse = json,
    }, done)
  end

  inspect.inventory = function(root, done)
    deps.ask.run({
      root = root,
      key = "inventory",
      tool = "ansible-inventory",
      args = { "--graph" },
      parse = lines(inventory.graph),
    }, done)
  end

  local key = function(query)
    local context = query.context
    return table.concat({
      "eval",
      query.host,
      context.role or context.path or "",
      context.play and context.play.row or "",
      query.roles and "roles" or "",
      query.expression,
    }, "\n")
  end

  inspect.evaluated = function(root, query)
    return deps.ask.cached(root, key(query))
  end

  inspect.evaluate = function(root, query, done)
    count = count + 1
    local path = vim.fs.joinpath(query.context.dir, (".pantry-eval-%d-%d.yml"):format(deps.pid(), count))
    local tag = deps.tag()
    local playbook = evaluate.playbook(query, tag)
    deps.ask.run({
      root = root,
      key = key(query),
      tool = "ansible-playbook",
      args = evaluate.args(path, tag),
      parse = evaluate.parse,
      prepare = function()
        deps.write_file(path, playbook)
      end,
      cleanup = function()
        deps.remove(path)
      end,
    }, done)
  end

  return inspect
end

return M
