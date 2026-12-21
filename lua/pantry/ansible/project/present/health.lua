local M = {}

M.parser = function(found)
  if found then
    return { "ok", "The yaml tree-sitter parser is installed, so the jar can read the project." }
  end
  return {
    "warn",
    "The yaml tree-sitter parser is missing. gf, K, the uses list, the outline, the warnings and the "
      .. "completion need it to read the project. Install it, for example with :TSInstall yaml.",
  }
end

return M
