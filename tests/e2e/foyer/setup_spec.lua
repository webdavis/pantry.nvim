local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repository = require("tests.helpers.foyer").repository
local n = Helpers.n
local eq = t.eq

t.describe("foyer setup", function()
  local start_with = function(commands, arguments)
    local init = vim.fn.tempname() .. ".vim"
    vim.fn.writefile(vim.list_extend({ "source scripts/minimal_init.lua" }, commands), init)
    n.clear({ args = vim.list_extend({ "-u", init }, arguments or {}) })
  end

  local start = function(...)
    start_with({ ... })
  end

  local lines = function()
    local drawn = n.api.nvim_buf_get_lines(0, 0, -1, false)
    while drawn[1] == "" do
      table.remove(drawn, 1)
    end
    local indent = #(drawn[1] or ""):match("^ *")
    return vim.tbl_map(function(line)
      return line:sub(indent + 1)
    end, drawn)
  end

  local wait_until = function(is_ready)
    for _ = 1, 250 do
      local ready = is_ready()
      if ready then
        return ready
      end
      vim.uv.sleep(20)
    end
    error("foyer did not show the changed file and its line count")
  end

  t.it("a bare start in a repository shows its branch, changed file and task, and a key opens the task", function()
    local decoy = repository("decoy", { ["decoy.txt"] = { "decoy" } })
    local root =
      repository("trunk", { ["committed.txt"] = { "one" }, ["TASKS.md"] = { "# Tasks", "", "- [ ] Write the docs" } })
    vim.fn.writefile({ "one", "two" }, root .. "/committed.txt")

    start(
      "cd " .. vim.fn.fnameescape(root),
      ("lua vim.env.GIT_DIR = %q"):format(decoy .. "/.git"),
      "lua require('pantry').setup({ foyer = {} })"
    )
    local drawn = wait_until(function()
      local drawn = vim.tbl_filter(function(line)
        return line ~= ""
      end, vim.tbl_map(vim.trim, n.api.nvim_buf_get_lines(0, 0, -1, false)))
      local counted = vim.iter(drawn):any(function(line)
        return line:match("^1  M  committed%.txt%s+%+1$") ~= nil
      end)
      return counted and drawn
    end)

    eq({
      vim.fs.basename(root) .. "   trunk",
      "Changed (1)",
      "Tasks  TASKS.md",
      "2  Write the docs",
    }, { drawn[1], drawn[2], drawn[4], drawn[5] })

    local screen = n.api.nvim_get_current_buf()

    Helpers.type_keys("2")
    eq(root .. "/TASKS.md", n.api.nvim_buf_get_name(0))
    eq(3, n.api.nvim_win_get_cursor(0)[1])
    eq(false, n.api.nvim_buf_is_valid(screen))
  end)

  t.it("a start with a file argument shows the file", function()
    local path = vim.fn.tempname()
    vim.fn.writefile({ "the file" }, path)
    n.clear({ args = { "-u", "scripts/minimal_init.lua", "-c", "lua require('pantry').setup({ foyer = {} })", path } })
    eq({ "the file" }, lines())
  end)

  t.it("a start with a command to run shows no screen", function()
    start_with({ "lua require('pantry').setup({ foyer = { pins = { r = 'README.md' } } })" }, { "+set ft=lua" })
    wait_until(function()
      return n.api.nvim_get_vvar("vim_did_enter") == 1
    end)
    vim.uv.sleep(300)

    eq({ "", "lua" }, { n.api.nvim_buf_get_name(0), n.api.nvim_get_option_value("filetype", { buf = 0 }) })
  end)

  t.it("checkhealth pantry warns that foyer loses its git facts without git", function()
    start("lua require('pantry').setup({ foyer = { autoopen = false } })", "lua vim.env.PATH = ''")

    n.command("checkhealth pantry")

    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    local warning = "git is not installed. The foyer screen shows no branch and no Changed section. "
      .. "Recent lists files that git ignores."
    eq(true, report:find(warning, 1, true) ~= nil)
  end)
end)
