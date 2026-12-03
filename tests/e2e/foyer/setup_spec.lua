local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("foyer setup", function()
  local git = function(root, ...)
    local identity = { "-c", "user.name=Test", "-c", "user.email=test@example.invalid", "-c", "commit.gpgsign=false" }
    local command = vim.list_extend(vim.list_extend({ "git", "-C", root }, identity), { ... })
    local result = vim.system(command):wait()
    assert(result.code == 0, table.concat(command, " ") .. " failed: " .. tostring(result.stderr))
  end

  local repository = function(branch, files)
    local root = vim.fn.tempname()
    vim.fn.mkdir(root, "p")
    root = vim.uv.fs_realpath(root)
    git(root, "init", "--quiet", "--initial-branch=" .. branch)
    for name, lines in pairs(files) do
      vim.fn.writefile(lines, root .. "/" .. name)
    end
    git(root, "add", ".")
    git(root, "commit", "--quiet", "-m", "first")
    return root
  end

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
      if is_ready() then
        return
      end
      vim.uv.sleep(20)
    end
  end

  t.it("a bare start in a repository shows its branch, changed file and task, and a key opens the task", function()
    local decoy = repository("decoy", { ["decoy.txt"] = { "decoy" } })
    local root =
      repository("trunk", { ["committed.txt"] = { "one" }, ["TASKS.md"] = { "# Tasks", "", "- [ ] Write the docs" } })
    vim.fn.writefile({ "one", "two" }, root .. "/committed.txt")

    start(
      "cd " .. root,
      ("lua vim.env.GIT_DIR = %q"):format(decoy .. "/.git"),
      "lua require('pantry').setup({ foyer = {} })"
    )
    local trimmed = function()
      return vim.tbl_map(vim.trim, n.api.nvim_buf_get_lines(0, 0, -1, false))
    end
    local row = "│  1  ● modified  committed.txt" .. string.rep(" ", 27) .. "+1  ▰▱▱▱▱  now │"
    wait_until(function()
      return vim.tbl_contains(trimmed(), row)
    end)

    local folder = vim.fs.basename(root)
    local screen = n.api.nvim_get_current_buf()
    local drawn = vim.tbl_filter(function(line)
      return line ~= ""
    end, trimmed())
    eq(true, vim.startswith(drawn[1], folder .. "   …"))
    eq("trunk    last commit just now · first", drawn[2])
    eq(true, vim.tbl_contains(drawn, row))
    eq(true, vim.tbl_contains(drawn, "│  2  ☐ Write the docs" .. string.rep(" ", 51) .. "│"))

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
end)
