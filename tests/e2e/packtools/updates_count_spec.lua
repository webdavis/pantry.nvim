local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ check_updates = %s, plugins = { { src = %q, when = "startup" } } })
vim.api.nvim_create_autocmd("User", {
  pattern = "PacktoolsUpdatesCount",
  callback = function()
    vim.fn.writefile({ tostring(require("pantry.packtools").updates_count()) }, %q)
    vim.cmd("qa!")
  end,
})
]]

local nvim = function(home, args)
  local argv = vim.list_extend({ vim.v.progpath, "--headless", "-u", home .. "/init.lua" }, args)
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait(10000)
end

t.describe("packtools updates count in the background", function()
  local home

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("counts the plugins with new commits after the first screen and says so with an event", function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    local write = function(mode)
      local lines = config:format(vim.fn.getcwd(), mode, repo, home .. "/count.txt")
      vim.fn.writefile(vim.split(lines, "\n"), home .. "/init.lua")
    end
    write("false")
    nvim(home, { "+lua require('pantry.packtools').json('restore')", "+qa" })
    repos.git(repo, "commit", "-q", "--allow-empty", "-m", "newer")
    write('"daily"')

    local first = nvim(home, {})

    t.eq({ 0, { "1" } }, { first.code, vim.fn.readfile(home .. "/count.txt") })
  end)
end)
