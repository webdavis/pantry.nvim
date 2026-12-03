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

local M = {}

local get = function(name)
  return vim.api.nvim_get_hl(0, { name = name, create = false })
end

M.new = function()
  local highlights = {}
  local owned = {}
  local group

  local define = function()
    for name, target in pairs(links) do
      local current = get(name)
      if next(current) == nil then
        local link = { link = target }
        vim.api.nvim_set_hl(0, name, link)
        owned[name] = link
      elseif not vim.deep_equal(owned[name], current) then
        owned[name] = nil
      end
    end
  end

  highlights.install = function()
    if group then
      return
    end
    group = vim.api.nvim_create_augroup("pantry.foyer.highlights", {})
    define()
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = group,
      callback = define,
    })
  end

  highlights.remove = function()
    if group then
      vim.api.nvim_del_augroup_by_id(group)
      group = nil
    end
    for name, link in pairs(owned) do
      if vim.deep_equal(get(name), link) then
        vim.api.nvim_set_hl(0, name, {})
      end
    end
    owned = {}
  end

  return highlights
end

return M
