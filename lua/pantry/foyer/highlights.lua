local links = {
  PantryFoyerTitle = "Title",
  PantryFoyerPath = "Comment",
  PantryFoyerBranch = "DiffAdd",
  PantryFoyerTracking = "Special",
  PantryFoyerCommit = "Comment",
  PantryFoyerBorder = "FloatBorder",
  PantryFoyerSummary = "Comment",
  PantryFoyerKey = "Pmenu",
  PantryFoyerKeyCurrent = "PmenuSel",
  PantryFoyerCursorRow = "CursorLine",
  PantryFoyerCursorBar = "Special",
  PantryFoyerModified = "Changed",
  PantryFoyerStaged = "Added",
  PantryFoyerDeleted = "Removed",
  PantryFoyerNew = "Special",
  PantryFoyerRenamed = "Changed",
  PantryFoyerDirectory = "Comment",
  PantryFoyerName = "@markup.strong",
  PantryFoyerAdded = "Added",
  PantryFoyerRemoved = "Removed",
  PantryFoyerUntracked = "Comment",
  PantryFoyerTime = "Comment",
  PantryFoyerCheckbox = "Comment",
  PantryFoyerDue = "DiffChange",
  PantryFoyerPriority = "DiagnosticWarn",
  PantryFoyerProblem = "Comment",
  PantryFoyerLabel = "Comment",
  PantryFoyerHint = "NonText",
}

local define = function()
  for name, target in pairs(links) do
    local current = vim.api.nvim_get_hl(0, { name = name })
    current.default = nil
    vim.api.nvim_set_hl(0, name, { link = target, default = next(current) ~= nil })
  end
end

local M = {}

M.install = function()
  define()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("pantry.foyer.highlights", {}),
    callback = define,
  })
end

M.remove = function()
  pcall(vim.api.nvim_del_augroup_by_name, "pantry.foyer.highlights")
  for name, target in pairs(links) do
    if vim.api.nvim_get_hl(0, { name = name }).link == target then
      vim.api.nvim_set_hl(0, name, {})
    end
  end
end

return M
