local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq
local project = require("tests.helpers.ansible_project")

local float_lines = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
      end
    end
    return {}
  ]])
end

local wait_float = function(text)
  ansible.wait_for(
    [[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        local lines = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false), "\n")
        return lines:find(arg, 1, true) ~= nil
      end
    end
  ]],
    text
  )
end

t.describe("ansible K", function()
  Helpers.new_child()

  t.it("K on a template line shows the template's path and first lines in a float, and keeps the cursor", function()
    local root = ansible.project({
      ["roles/web/tasks/main.yml"] = { "- template:", "    src: motd.j2", "    dest: /etc/motd" },
      ["roles/web/templates/motd.j2"] = { "Welcome to {{ inventory_hostname }}" },
    })
    ansible.setup()
    n.command("edit " .. root .. "/roles/web/tasks/main.yml")
    n.fn.cursor(2, 1)
    local window = n.api.nvim_get_current_win()

    n.feed("K")

    eq({ "**roles/web/templates/motd.j2**", "```", "Welcome to {{ inventory_hostname }}", "```" }, float_lines())
    eq(window, n.api.nvim_get_current_win())
  end)

  t.it("K on another line while a float is still open shows the new answer, and keeps the cursor", function()
    local root = ansible.project({
      ["site.yml"] = { "- hosts: all", "  tasks:", "    - include_tasks: a.yml", "    - include_tasks: b.yml" },
      ["a.yml"] = { "- debug: msg=a" },
      ["b.yml"] = { "- debug: msg=b" },
    })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(3, 1)
    local window = n.api.nvim_get_current_win()

    n.feed("KjK")

    eq({ "**b.yml**", "```yaml", "- debug: msg=b", "```" }, float_lines())
    eq(window, n.api.nvim_get_current_win())
  end)

  t.it("K where the jar has nothing to say runs the K mapping the buffer had before", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all", "  # nothing" } })
    n.exec_lua([[
      vim.api.nvim_create_autocmd("BufReadPost", {
        callback = function(event)
          vim.keymap.set("n", "K", function() _G.hovered = true end, { buffer = event.buf })
        end,
      })
    ]])
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(2, 4)

    n.feed("K")

    eq(true, n.exec_lua("return _G.hovered"))
  end)

  t.it("K on a module asks ansible-doc in the background, then shows its docs and keeps them", function()
    ansible.needs_ansible()
    local root = ansible.project({ ["site.yml"] = ansible.playbook({ "- ansible.builtin.debug:", "    msg: hi" }) })
    project.tools(root)
    ansible.setup({ trusted_folders = { root } })
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(6, 8)

    n.feed("K")
    local first = float_lines()[1]

    wait_float("Print statements")
    n.command("normal! j")
    n.command("normal! k")
    n.feed("K")

    eq("Asking Ansible about **ansible.builtin.debug**…", first)
    wait_float("**ansible.builtin.debug**  Print statements during execution")
  end)

  t.it("K on a module reads its docs without the project's configuration, so no plugin of the project runs", function()
    ansible.needs_ansible()
    local root = ansible.project({
      ["ansible.cfg"] = { "[defaults]", "library = library", "doc_fragment_plugins = fragments" },
      ["site.yml"] = ansible.playbook({ "- mymod: {}" }),
      ["library/mymod.py"] = {
        'DOCUMENTATION = """',
        "module: mymod",
        "short_description: A scratch module",
        "extends_documentation_fragment: [mark]",
        '"""',
      },
    })
    local mark = root .. "/MARK-fragment"
    vim.fn.mkdir(root .. "/fragments", "p")
    vim.fn.writefile({
      ("open(%q, 'w').close()"):format(mark),
      "class ModuleDocFragment:",
      "    DOCUMENTATION = 'options: {}'",
    }, root .. "/fragments/mark.py")
    project.tools(root)
    ansible.setup({ trusted_folders = { root } })
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(6, 8)

    n.feed("K")

    wait_float("mymod")
    ansible.wait_for("return #vim.api.nvim_get_proc_children(vim.fn.getpid()) == 0")
    eq(nil, vim.uv.fs_stat(mark))
  end)

  t.it("K on a module in a uv project whose environment does not exist yet says so, and creates none", function()
    local root =
      ansible.project({ ["uv.lock"] = { "version = 1" }, ["site.yml"] = ansible.playbook({ "- debug: {}" }) })
    ansible.setup({ trusted_folders = { root } })
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(6, 8)

    n.feed("K")

    wait_float("The project's environment does not exist yet. Run uv sync in the project, then ask again.")
    eq(nil, vim.uv.fs_stat(root .. "/.venv"))
  end)

  local marking_doc = function(dir, mark)
    vim.fn.mkdir(dir, "p")
    vim.fn.writefile({ "#!/bin/sh", "touch " .. mark, "echo '{}'" }, dir .. "/ansible-doc")
    vim.fn.setfperm(dir .. "/ansible-doc", "rwxr-xr-x")
  end

  local untrusted_doc = function(path)
    local root = ansible.project({ ["site.yml"] = ansible.playbook({ "- debug: {}" }) })
    marking_doc(root .. "/.venv/bin", root .. "/MARK-project")
    n.exec_lua("vim.env.PATH = ...", path)
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(6, 8)
    n.feed("K")
    return root
  end

  t.it("K on a module of a folder that is not trusted runs your own ansible-doc, never the project's", function()
    local own = vim.fn.tempname()
    marking_doc(own, own .. "/MARK-own")

    local root = untrusted_doc(own .. ":/usr/bin:/bin")

    ansible.wait_for("return vim.uv.fs_stat(arg) ~= nil", own .. "/MARK-own")
    ansible.wait_for("return #vim.api.nvim_get_proc_children(vim.fn.getpid()) == 0")
    eq({ "n", {} }, { n.api.nvim_get_mode().mode, vim.fn.glob(root .. "/MARK-*", true, true) })
  end)

  t.it(
    "K on a module of a folder that is not trusted, with no ansible-doc of your own, asks nothing and says why",
    function()
      local root = untrusted_doc(vim.fn.tempname() .. ":/usr/bin:/bin")

      wait_float("No ansible-doc on your PATH, and the jar runs none of the project's programs until you trust it")
      eq({ "n", {} }, { n.api.nvim_get_mode().mode, vim.fn.glob(root .. "/MARK-*", true, true) })
    end
  )
end)
