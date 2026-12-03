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
    local shown_path = drawn[1]:match("^(%S+)%s+(.*)$")
    eq(folder, shown_path)
    local path = drawn[1]:sub(#folder + 4)
    if vim.startswith(path, "…") then
      eq(true, vim.endswith(root, path:sub(#"…" + 1)))
    else
      eq(root, path)
    end
    eq(true, vim.iter(drawn):any(function(line)
      return line:match("│%s+2%s+☐ Write the docs%s+│") ~= nil
    end))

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
end)
