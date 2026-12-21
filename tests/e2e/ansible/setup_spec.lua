local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local described = function(lhs)
  local desc = n.exec_lua("return vim.fn.maparg(..., 'n', false, true).desc", lhs)
  return desc ~= vim.NIL and desc or nil
end

local setup = function(opts)
  n.exec_lua("require('pantry.ansible').setup(...)", opts)
end

t.describe("ansible setup", function()
  Helpers.new_child()

  t.it("setup refuses a bad option by its full name before it changes anything", function()
    local refuses = function(opts, message)
      t.matches(message, t.pcall_err(setup, opts), true)
    end

    refuses({ comand = "x" }, "pantry.ansible.comand: expected a known option")
    refuses({ command = {} }, "pantry.ansible.command: expected a program name or a list of words")
    refuses({ command = "" }, "pantry.ansible.command: expected a program name or a list of words")
    refuses({ keys = { ["<leader>ar"] = "runn" } }, "pantry.ansible.keys[<leader>ar]: expected one of")
    refuses({ enabled = "yes" }, "pantry.ansible.enabled")
    refuses({ trusted_folders = { folder = "/repo" } }, "pantry.ansible.trusted_folders: expected a list of folders")
    refuses({ trusted_folders = { "relative" } }, "pantry.ansible.trusted_folders[1]: expected an absolute folder path")
    eq(false, n.exec_lua("return require('pantry.ansible').is_enabled()"))
    eq(0, n.fn.exists(":Ansible"))
  end)

  t.it("keys map only in buffers yamlect names Ansible, and disable removes them and :Ansible", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" }, ["notes.txt"] = { "notes" } })
    ansible.setup({ keys = { ["<leader>ar"] = "run" } })
    n.command("edit " .. root .. "/site.yml")
    local in_playbook = described("\\ar")
    n.command("edit " .. root .. "/notes.txt")
    local in_notes = described("\\ar")
    n.command("edit " .. root .. "/site.yml")

    n.exec_lua("require('pantry.ansible').disable()")

    eq({ "ansible: Run the playbook or role", nil }, { in_playbook, in_notes })
    eq({ nil, 0, false }, {
      described("\\ar"),
      n.fn.exists(":Ansible"),
      n.exec_lua("return require('pantry.ansible').is_enabled()"),
    })
  end)

  t.it("a second setup keeps one copy of each key and drops the keys it no longer lists", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ keys = { ["<leader>ar"] = "run", ["<leader>ad"] = "dry-run" } })
    n.command("edit " .. root .. "/site.yml")

    ansible.setup({ keys = { ["<leader>ar"] = "dry-run" } })

    eq({ "ansible: Dry run the playbook or role with --check --diff", nil }, { described("\\ar"), described("\\ad") })
  end)

  t.it("disable stops a run that is still going", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "sh", "-c", "sleep 30" } })
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible run")
    local pid = n.exec_lua([[
      for _, chan in ipairs(vim.api.nvim_list_chans()) do
        if chan.pty then return vim.fn.jobpid(chan.id) end
      end
    ]])

    n.exec_lua("require('pantry.ansible').disable()")

    ansible.wait_for("return not vim.uv.kill(arg, 0)", pid)
  end)

  t.it("checkhealth names the Ansible the project runs", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" }, ["uv.lock"] = {}, ["bin/uv"] = { "#!/bin/sh" } })
    n.exec_lua(
      "vim.fn.setfperm(..., 'rwxr-xr-x'); vim.env.PATH = vim.fs.dirname(...) .. ':' .. vim.env.PATH",
      root .. "/bin/uv"
    )
    n.exec_lua("require('pantry').setup({ yamlect = {}, ansible = { trusted_folders = { ... } } })", root)
    n.command("cd " .. root)

    n.command("checkhealth pantry")

    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find(root .. " runs uv run ansible-playbook", 1, true) ~= nil)
    eq(true, report:find("does not run. Run uv sync.", 1, true) ~= nil)
  end)

  t.it(
    "checkhealth runs nothing of a project in a folder that is not trusted, and names what it would check",
    function()
      local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
      vim.fn.mkdir(root .. "/.venv/bin", "p")
      vim.fn.writefile({ "#!/bin/sh", "touch " .. root .. "/MARK-health" }, root .. "/.venv/bin/ansible-playbook")
      vim.fn.setfperm(root .. "/.venv/bin/ansible-playbook", "rwxr-xr-x")
      n.exec_lua("require('pantry').setup({ yamlect = {}, ansible = {} })")
      n.command("cd " .. root)

      n.command("checkhealth pantry")

      local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
      local line = ("%s runs %s/.venv/bin/ansible-playbook. Its .venv/bin/ansible-playbook is not run to check it"):format(
        root,
        root
      )
      eq({ true, {} }, { report:find(line, 1, true) ~= nil, vim.fn.glob(root .. "/MARK-*", true, true) })
    end
  )
end)
