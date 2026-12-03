local links = {
  PantrySearchHint = "NonText",
  PantrySearchPosition = "DiagnosticVirtualTextInfo",
  PantrySearchFold = "DiagnosticVirtualTextInfo",
  PantrySearchBadge = "CurSearch",
  PantrySearchNumber = "DiagnosticVirtualTextHint",
  PantrySearchMapTrack = "PmenuSbar",
  PantrySearchMapThumb = "PmenuThumb",
  PantrySearchMap = "Search",
  PantrySearchMapCurrent = "CurSearch",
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

return function()
  define()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("pantry.search.highlights", {}),
    callback = define,
  })
end
