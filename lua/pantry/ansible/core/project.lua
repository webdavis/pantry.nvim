local M = {}

M.program = function(tool, facts)
  if facts.uv_lock then
    return { "uv", "run", tool }
  elseif facts.venv then
    return { vim.fs.joinpath(facts.root, ".venv", "bin", tool) }
  end
  return { tool }
end

-- Queries never use uv run, which would create and fill the environment first.
M.query = function(tool, facts)
  if facts.venv then
    return { vim.fs.joinpath(facts.root, ".venv", "bin", tool) }
  elseif facts.uv_lock then
    return nil
  end
  return { tool }
end

M.playbook = function(command, facts)
  return command or M.program("ansible-playbook", facts)
end

M.tool = function(playbook, name)
  local last = playbook[#playbook]
  if vim.fs.basename(last) ~= "ansible-playbook" then
    return nil
  end
  local argv = vim.list_extend({}, playbook)
  argv[#argv] = last:sub(1, #last - #"ansible-playbook") .. name
  return argv
end

M.unsaved = function(root, buffers)
  local found = {}
  for _, buffer in ipairs(buffers) do
    if buffer.modified and vim.startswith(buffer.name, root .. "/") then
      found[#found + 1] = buffer.buf
    end
  end
  return found
end

return M
