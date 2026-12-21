local plugin = require("pantry.helptools.adapters.plugin")

local dir_of = function(name)
  for _, path in ipairs(vim.api.nvim_list_runtime_paths()) do
    if vim.fs.basename(path) == name then
      return path
    end
  end
end

local snacks_source = { issues = "gh_issue", pulls = "gh_pr" }

return {
  config_files = function()
    local files = vim.fn.globpath(vim.fn.stdpath("config"), "**/*.{lua,vim}", false, true)
    return vim.tbl_map(function(path)
      return { path = path, lines = vim.fn.readfile(path) }
    end, files)
  end,
  web = function(name)
    local dir = dir_of(name)
    return dir and require("pantry.helptools.core.web")(plugin.remote(dir))
  end,
  -- Hands issues and pull requests to Snacks' GitHub pickers when Snacks is loaded, else to the browser.
  open = function(kind, web)
    local snacks = package.loaded["snacks"]
    local source = snacks and snacks.picker and snacks_source[kind]
    if source and snacks.picker[source] then
      return snacks.picker[source]({ repo = web.repo:gsub("^https://github%.com/", "") })
    end
    vim.ui.open(web[kind])
  end,
}
