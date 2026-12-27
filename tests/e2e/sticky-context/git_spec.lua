local t = require("test.testutil")
local Helpers = require("tests.helpers")
local Folder = require("tests.folder")
local Screen = require("test.functional.ui.screen")
local n = Helpers.n

local SOURCE = {
  "local function sort()",
  "  local items = {}",
  "  items[1] = 1",
  "  items[2] = 2",
  "  table.sort(items)",
  "  return items",
  "end",
}

local repository

t.describe("sticky-context git header", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("shows the history of a tracked function with history on, without another cursor move", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ history = true })]])
    local file = repository()
    n.command("edit " .. vim.fn.fnameescape(file))
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
    local screen = Screen.new(80, 24, nil, n.get_session())

    n.exec_lua([[
      vim.fn.winrestview({ topline = 3, lnum = 6 })
      vim.api.nvim_exec_autocmds("WinScrolled", {})
    ]])

    screen:expect({ any = "3d ago · Stephen" })
  end)
end)

repository = function()
  local dir = Folder.make({})
  vim.fn.mkdir(dir .. "/src")
  local file = dir .. "/src/sort.lua"
  vim.fn.writefile(SOURCE, file)
  local git = function(...)
    local command = { "git", "-C", dir, "-c", "core.hooksPath=/dev/null", "-c", "core.fsmonitor=false" }
    local date = "@" .. tostring(os.time() - 3 * 86400 - 60) .. " +0000"
    local result = vim
      .system(vim.list_extend(command, { ... }), {
        env = { GIT_AUTHOR_DATE = date, GIT_COMMITTER_DATE = date },
      })
      :wait(1000)
    assert(result.code == 0, result.stderr)
  end
  git("init", "-q")
  git("add", "src/sort.lua")
  git(
    "-c",
    "user.name=Stephen",
    "-c",
    "user.email=author@example.com",
    "-c",
    "commit.gpgSign=false",
    "commit",
    "-qm",
    "Sort"
  )
  return file
end
