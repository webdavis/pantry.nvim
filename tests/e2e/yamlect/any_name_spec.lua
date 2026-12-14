local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect files with any name", function()
  Helpers.new_child([[
    vim.cmd.filetype("on")
    require("pantry.yamlect").setup({
      rules = function(is)
        return { { glob = "inventory/*", type = is.ansible.inventory, any_name = true } }
      end,
    })
  ]])

  local function open(relative, lines, command)
    return n.exec_lua(function()
      local root = vim.fn.tempname()
      local path = root .. "/" .. relative
      vim.fn.mkdir(vim.fs.dirname(path), "p")
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile(lines, path)
      vim.cmd.edit(vim.fn.fnameescape(path))
      vim.cmd(command or "")
      local decision = require("pantry.yamlect").explain()
      return { vim.bo.filetype, vim.b.yamlect_type, decision and decision.source, decision and decision.rule }
    end)
  end

  t.it("names a file that a rule's glob matches", function()
    local result = open("inventory/production", { "[web]", "host1" })

    t.eq({ "yaml.ansible", "ansible.inventory", "user", 1 }, result)
  end)

  t.it("leaves Neovim's filetype on a file that no rule names", function()
    local result = open("init.lua", { "# yamlect: kubernetes" })

    t.eq({ "lua" }, result)
  end)

  t.it("keeps the type of a named file when it is saved", function()
    local result = open("inventory/production", { "[web]" }, "write")

    t.eq({ "yaml.ansible", "ansible.inventory", "user", 1 }, result)
  end)

  t.it("keeps a type after a rename to another name a rule matches", function()
    local result = open("inventory/production", { "[web]" }, "file %:h/staging")

    t.eq({ "yaml.ansible", "ansible.inventory", "user", 1 }, result)
  end)

  t.it("lets a session override change the type of a named file", function()
    local result = open("inventory/production", { "[web]" }, "Yamlect set ansible.vars")

    t.eq({ "yaml.ansible", "ansible.vars", "override" }, result)
  end)

  t.it("goes back to the rules when the override is reset", function()
    local result = open("inventory/production", { "[web]" }, "Yamlect set kubernetes\nYamlect reset")

    t.eq({ "yaml.ansible", "ansible.inventory", "user", 1 }, result)
  end)

  local stops = {
    { "a rule stops naming it", "lua require('pantry.yamlect').setup()" },
    { "yamlect is disabled", "lua require('pantry.yamlect').disable()" },
  }
  for _, example in ipairs(stops) do
    t.it("gives a file back Neovim's own filetype when " .. example[1], function()
      local result = n.exec_lua(function(command)
        local root = vim.fn.tempname()
        vim.fn.mkdir(root .. "/.git", "p")
        vim.fn.mkdir(root .. "/inventory", "p")
        local paths = { root .. "/inventory/hosts.cfg", root .. "/inventory/production" }
        local buffers = {}
        for index, path in ipairs(paths) do
          vim.fn.writefile({ "[web]" }, path)
          vim.cmd.edit(vim.fn.fnameescape(path))
          buffers[index] = vim.api.nvim_get_current_buf()
        end
        assert(vim.bo[buffers[1]].filetype == "yaml.ansible" and vim.bo[buffers[2]].filetype == "yaml.ansible")

        vim.cmd(command)
        vim.cmd("bufdo edit!")

        return { vim.bo[buffers[1]].filetype, vim.bo[buffers[2]].filetype }
      end, example[2])

      t.eq({ "cfg", "" }, result)
    end)
  end
end)
