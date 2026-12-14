local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repository = require("tests.helpers.foyer").repository
local n = Helpers.n
local eq = t.eq

t.describe("foyer setup", function()
  local start = function(...)
    local arguments = { "-u", "scripts/minimal_init.lua" }
    for _, command in ipairs({ ... }) do
      vim.list_extend(arguments, { "-c", command })
    end
    n.clear({ args = arguments })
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
    error("foyer did not show the changed file and last commit")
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
      local commit = drawn[2] and drawn[2]:match("^trunk%s+last commit .*· first$")
      local change = vim.iter(drawn):any(function(line)
        return line:match("│%s+1%s+● modified%s+committed%.txt%s+%+1%s") ~= nil
      end)
      return commit and change and drawn
    end)

    local folder = vim.fs.basename(root)
    eq(folder, drawn[1]:match("^(%S+)%s+"))
    local path = drawn[1]:sub(#folder + 4)
    local expected = vim.fn.fnamemodify(root, ":~")
    if vim.startswith(path, "…") then
      local visible = path:sub(#"…" + 1)
      eq(true, visible ~= "" and vim.endswith(expected, visible))
    else
      eq(expected, path)
    end
    local task = vim.iter(drawn):any(function(line)
      return line:match("│%s+2%s+☐ Write the docs%s+│") ~= nil
    end)
    eq(true, task)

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

  t.it("checkhealth pantry warns that foyer loses its git facts without git", function()
    start("lua require('pantry').setup({ foyer = { autoopen = false } })", "lua vim.env.PATH = ''")

    n.command("checkhealth pantry")

    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    local warning = "git is not installed. The foyer screen shows no branch, no commits and no Work in progress card. "
      .. "Recent in this project lists files that git ignores."
    eq(true, report:find(warning, 1, true) ~= nil)
  end)
end)
