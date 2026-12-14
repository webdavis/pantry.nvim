local links = {
  PantrySearchHint = "NonText",
  PantrySearchPosition = "DiagnosticVirtualTextInfo",
  PantrySearchFold = "DiagnosticVirtualTextInfo",
  PantrySearchBadge = "CurSearch",
  PantrySearchNumber = "DiagnosticVirtualTextHint",
  PantrySearchScrollbarTrack = "PmenuSbar",
  PantrySearchScrollbarThumb = "PmenuThumb",
  PantrySearchScrollbar = "Search",
  PantrySearchScrollbarCurrent = "CurSearch",
  PantrySearchWrap = "IncSearch",
  PantrySearchListMatch = "Search",
  PantrySearchListLine = "LineNr",
  PantrySearchListFile = "Directory",
  PantrySearchListTitle = "Title",
}

local define = function()
  for name, target in pairs(links) do
    vim.api.nvim_set_hl(0, name, { link = target, default = true })
  end
end

local M = {}

local group = "pantry.search.highlights"

M.attach = function()
  define()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup(group, {}),
    callback = define,
  })
end

M.detach = function()
  vim.api.nvim_create_augroup(group, {})
end

return M
