local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

local function launch(user_pattern)
  n.clear({ args = { "-u", "scripts/minimal_init.lua" } })
  return n.exec_lua(function(pattern)
    vim.cmd.filetype("on")
    if pattern then
      vim.filetype.add({ pattern = { [".*/inventory/.*"] = pattern } })
    end
    require("pantry.yamlect").setup({
      rules = function(is)
        return {
          { glob = "inventory/*", type = is.ansible.inventory, any_name = true },
          { glob = "templates/*.tpl", type = is.helm.template, any_name = true },
        }
      end,
    })
    local root = vim.fn.tempname()
    vim.fn.mkdir(root .. "/.git", "p")
    local filetypes = {}
    for _, relative in ipairs({ "inventory/production", "templates/_helpers.tpl" }) do
      local path = root .. "/" .. relative
      vim.fn.mkdir(vim.fs.dirname(path), "p")
      vim.fn.writefile({ "x" }, path)
      vim.cmd.edit(vim.fn.fnameescape(path))
      filetypes[#filetypes + 1] = vim.bo.filetype
    end
    return filetypes
  end, user_pattern)
end

t.describe("yamlect precedence", function()
  t.it("wins over a user pattern without a priority on every launch", function()
    local results, expected = {}, {}
    for index = 1, 20 do
      results[index] = launch("dosini")
      expected[index] = { "yaml.ansible", "helm" }
    end

    t.eq(expected, results)
  end)

  t.it("loses to a user pattern with a priority above 100", function()
    local result = launch({ "dosini", { priority = 101 } })

    t.eq({ "dosini", "helm" }, result)
  end)
end)
