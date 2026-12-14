local M = {}

M.program = function(tool, facts)
  if facts.uv_lock then
    return { "uv", "run", tool }
  elseif facts.venv then
    return { vim.fs.joinpath(facts.root, ".venv", "bin", tool) }
  end
  return { tool }
end

M.playbook = function(command, facts)
  return command or M.program("ansible-playbook", facts)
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
