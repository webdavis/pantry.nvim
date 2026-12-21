local M = {}

M.question = function(root)
  return ("ansible: %s is not a trusted folder. Let the jar run its programs, inventory, plugins and vault password script?"):format(
    root
  )
end

M.already = function(root)
  return ("ansible: the jar already runs the programs of %s."):format(root)
end

M.approved = function(root)
  return ("ansible: the jar runs the programs of %s until Neovim quits."):format(root)
end

return M
