-- Neovim lets no window or text change while it computes a completion or an <expr> mapping.
-- Calls `update` and says whether Neovim let it through.
return function(update, ...)
  local ok, problem = pcall(update, ...)
  if not ok and not tostring(problem):find("E565:", 1, true) then
    error(problem, 0)
  end
  return ok
end
