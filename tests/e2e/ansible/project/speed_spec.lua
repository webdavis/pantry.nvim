local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local project = require("tests.helpers.ansible_project")
local n = Helpers.n
local eq = t.eq

local WARNING = "- debug: msg={{ nowhere }}"

-- Counts from now on each time a file is parsed and each time the index of one file is built.
local count_work = function()
  n.exec_lua([[
    _G.work = { parses = 0, walks = 0 }
    local count = function(module, name, key)
      local original = module[name]
      module[name] = function(...)
        _G.work[key] = _G.work[key] + 1
        return original(...)
      end
    end
    count(require("pantry.ansible.project.yaml"), "read", "parses")
    count(require("pantry.ansible.project.core.index"), "part", "walks")
  ]])
end

-- Gives the work counted since the last call.
local work = function()
  return n.exec_lua([[
    local done = _G.work
    _G.work = { parses = 0, walks = 0 }
    return done
  ]])
end

local warned = function(count)
  ansible.wait_for("return #vim.diagnostic.get(0) == arg", count)
end

-- Opens the first task file of a project of 231 files with one warning in it, and waits for the warning.
local open = function()
  local root = project.large()
  local first = root .. "/roles/role1/tasks/t1.yml"
  vim.fn.writefile(vim.list_extend({ WARNING }, vim.fn.readfile(first)), first)
  ansible.setup()
  count_work()
  n.command("edit " .. first)
  warned(1)
  return root
end

t.describe("ansible in a project of 231 files", function()
  Helpers.new_child()

  t.it("opening a file parses and indexes each file once", function()
    open()

    -- Neovim changes the opened buffer once more after the jar has started to read it, so that file is parsed twice.
    eq({ parses = 232, walks = 231 }, work())
  end)

  t.it("an edit parses and indexes again only the edited file", function()
    open()
    work()

    n.api.nvim_buf_set_lines(0, 0, 0, false, { WARNING })
    n.exec_lua("vim.api.nvim_exec_autocmds('TextChanged', { buffer = 0 })")
    warned(2)

    eq({ parses = 1, walks = 1 }, work())
  end)

  t.it("completion, K and gf reuse the index", function()
    local root = open()
    local defaults = root .. "/roles/role1/defaults/main.yml"
    n.command("edit " .. defaults)
    n.command("buffer #")
    n.exec_lua("require('pantry.ansible').completions()")
    work()

    for _ = 1, 10 do
      n.fn.cursor(7, 12)
      eq(true, n.exec_lua("return require('pantry.ansible').completions() ~= nil"))
    end
    n.fn.cursor(4, 16)
    n.exec_lua("vim.api.nvim_feedkeys('K', 'mx', false)")
    eq(
      true,
      n.exec_lua([[return vim.iter(vim.api.nvim_list_wins()):any(function(win)
        return vim.api.nvim_win_get_config(win).relative ~= ""
      end)]])
    )
    n.fn.cursor(4, 16)
    n.exec_lua("vim.api.nvim_feedkeys('gf', 'mx', false)")
    eq(defaults, n.api.nvim_buf_get_name(0))

    eq({ parses = 0, walks = 0 }, work())
  end)
end)
