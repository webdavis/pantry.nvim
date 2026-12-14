local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

local rule = 'local is = ...; return {{ glob = "inventory/*", type = is.ansible.inventory, any_name = true }}'

local function run(trusted, change)
  return n.exec_lua(function(trusted_folder, steps, rules_text)
    local yamlect = require("pantry.yamlect")
    local root = vim.fn.tempname()
    vim.fn.mkdir(root .. "/.git", "p")
    vim.fn.mkdir(root .. "/inventory", "p")
    local hosts, rules = root .. "/inventory/hosts", root .. "/.yamlect.lua"
    vim.fn.writefile({ "[web]" }, hosts)
    local opts = { trusted_folders = trusted_folder and { root } or nil }
    yamlect.setup(opts)
    local context = {
      opts = opts,
      rules_text = rules_text,
      write_rules = function(text)
        vim.fn.writefile(vim.split(text, "\n"), rules)
      end,
      edit_rules = function(text)
        vim.cmd.edit(vim.fn.fnameescape(rules))
        vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(text, "\n"))
      end,
    }
    if steps.before then
      assert(loadstring(steps.before))(context)
    end
    vim.cmd.edit(vim.fn.fnameescape(hosts))
    assert(loadstring(steps.change))(context)
    vim.cmd.edit(vim.fn.fnameescape(hosts))
    vim.cmd("edit!")
    return { vim.bo.filetype, vim.b.yamlect_type }
  end, trusted, change, rule)
end

t.describe("yamlect project rules for files of other names", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("sees a rules file created in Neovim", function()
    local result = run(true, {
      change = "local c = ...; c.edit_rules(c.rules_text); vim.cmd.write()",
    })

    t.eq({ "yaml.ansible", "ansible.inventory" }, result)
  end)

  t.it("sees a rule added to the rules file in Neovim", function()
    local result = run(true, {
      before = "local c = ...; c.write_rules('return {}')",
      change = "local c = ...; c.edit_rules(c.rules_text); vim.cmd.write()",
    })

    t.eq({ "yaml.ansible", "ansible.inventory" }, result)
  end)

  t.it("sees a rules file created outside Neovim once it is trusted", function()
    local result = run(false, {
      change = "local c = ...; c.write_rules(c.rules_text); c.edit_rules(c.rules_text); vim.cmd.Yamlect('trust')",
    })

    t.eq({ "yaml.ansible", "ansible.inventory" }, result)
  end)

  t.it("stops naming files once the rules file is denied", function()
    local result = run(true, {
      before = "local c = ...; c.write_rules(c.rules_text)",
      change = "assert(vim.b.yamlect_type); vim.cmd.Yamlect('deny')",
    })

    t.eq({ "" }, result)
  end)

  t.it("sees a rules file created outside Neovim after setup", function()
    local result = run(true, {
      change = "local c = ...; c.write_rules(c.rules_text); require('pantry.yamlect').setup(c.opts)",
    })

    t.eq({ "yaml.ansible", "ansible.inventory" }, result)
  end)

  t.it("sees a rules file created outside Neovim after disable and setup", function()
    local result = run(true, {
      change = table.concat({
        "local c = ...",
        "require('pantry.yamlect').disable()",
        "c.write_rules(c.rules_text)",
        "require('pantry.yamlect').setup(c.opts)",
      }, "; "),
    })

    t.eq({ "yaml.ansible", "ansible.inventory" }, result)
  end)
end)
