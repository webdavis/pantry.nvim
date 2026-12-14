local command = require("pantry.ansible.vault.core.command")
local text = require("pantry.ansible.vault.core.text")

local M = {}

M.new = function(deps)
  local lock = {}

  local run = function(root, args, password, input)
    local result = deps.system(vim.list_extend(deps.program(root), args), {
      cwd = root,
      env = command.env(password),
      stdin = command.stdin(password, input),
    })
    if result.code == 0 and (result.signal or 0) == 0 then
      return result.stdout
    end
    return nil, result.problem or command.problem(result.stderr or "")
  end

  lock.open = function(root, label, cipher)
    local source, missing = deps.secrets.source(root, label)
    if not source then
      return nil, missing
    end
    local plain, problem = run(root, command.decrypt(label, source.password, deps.script), source.password, cipher)
    if problem and problem.wrong then
      deps.secrets.forget(root, label)
    end
    return plain, problem or source
  end

  lock.seal = function(root, label, source, plain)
    local cipher, problem = run(root, command.encrypt(label, source.password, deps.script), source.password, plain)
    if cipher and text.label(cipher:match("^[^\n]*")) ~= label then
      return nil, { reason = "ansible-vault gave no vault text with the ID " .. label }
    end
    return cipher, problem
  end

  return lock
end

return M
