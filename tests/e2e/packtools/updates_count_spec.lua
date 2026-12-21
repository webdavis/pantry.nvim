local t = require("test.testutil")
local n = require("tests.helpers").n
local Screen = require("test.functional.ui.screen")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ check_updates = %s, plugins = { { src = %q, when = "startup" } } })
vim.api.nvim_create_autocmd("User", {
  pattern = "PacktoolsUpdatesCount",
  callback = function()
    vim.fn.writefile({ tostring(require("pantry.packtools").updates_count()) }, %q)
  end,
})
]]

local headless = function(home, args)
  local argv = vim.list_extend({ vim.v.progpath, "--headless", "-u", home .. "/init.lua" }, args)
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait(10000)
end

t.describe("packtools updates count in the background", function()
  local home

  t.before_each(function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    local write = function(mode)
      local lines = config:format(vim.fn.getcwd(), mode, repo, home .. "/count.txt")
      vim.fn.writefile(vim.split(lines, "\n"), home .. "/init.lua")
    end
    write("false")
    headless(home, { "+lua require('pantry.packtools').json('restore')", "+qa" })
    repos.git(repo, "commit", "-q", "--allow-empty", "-m", "newer")
    write('"daily"')
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("counts the plugins with new commits once a screen shows and says so with an event", function()
    n.clear({ args = { "-u", home .. "/init.lua" }, env = repos.xdg(home) })
    Screen.new(40, 5, nil, n.get_session())

    t.retry(nil, 10000, function()
      t.eq({ "1" }, vim.fn.readfile(home .. "/count.txt"))
    end)
  end)

  t.it("never checks in a Neovim with no screen", function()
    headless(home, { "+lua vim.defer_fn(function() vim.cmd('qa!') end, 3000)" })

    t.eq(0, vim.fn.filereadable(home .. "/state/nvim/packtools/update_check.json"))
  end)
end)
