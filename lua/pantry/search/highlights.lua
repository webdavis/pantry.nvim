local links = {
  PantrySearchHint = "NonText",
  PantrySearchPosition = "DiagnosticVirtualTextInfo",
  PantrySearchFold = "DiagnosticVirtualTextInfo",
  PantrySearchBadge = "CurSearch",
  PantrySearchNumber = "LineNr",
  PantrySearchScrollbarTrack = "PmenuSbar",
  PantrySearchScrollbarThumb = "PmenuThumb",
  PantrySearchScrollbar = "Search",
  PantrySearchScrollbarCurrent = "CurSearch",
  PantrySearchWrap = "IncSearch",
  PantrySearchListMatch = "CurSearch",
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
  pcall(vim.api.nvim_del_augroup_by_name, group)
  for name, target in pairs(links) do
    if vim.api.nvim_get_hl(0, { name = name, link = true }).link == target then
      vim.api.nvim_set_hl(0, name, {})
    end
  end
end

return M
