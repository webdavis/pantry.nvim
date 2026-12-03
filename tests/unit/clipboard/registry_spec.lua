local t = require("test.testutil")
local registry = require("pantry.clipboard.registry")
local eq = t.eq

t.describe("clipboard registry", function()
  t.it("resolve gives no key when you list none", function()
    eq({}, registry.resolve())
  end)

  t.it("resolve gives each listed key its named copy, or the copy you wrote for it", function()
    local mine = { desc = "Copy mine", text = function() end }

    local copies = registry.resolve({ ["<leader>yf"] = "filename", ["<leader>yq"] = mine })

    eq({ "Copy the file name", mine }, { copies["<leader>yf"].desc, copies["<leader>yq"] })
  end)

  t.it("resolve fails on a misspelt name, and says the key and the name", function()
    local message = t.pcall_err(registry.resolve, { ["<leader>yf"] = "flename" })

    t.matches('pantry.clipboard: <leader>yf maps to "flename", and no copy has that name', message, true)
  end)

  t.it("find gives the copy with a name, from any group", function()
    local descs = {}

    for _, name in ipairs({ "line", "filename", "github_link", "symbol", "diagnostic", "url" }) do
      table.insert(descs, registry.find(name).desc)
    end

    eq({
      "Copy the line",
      "Copy the file name",
      "Copy a GitHub link to the line",
      "Copy the name of the function or class around the cursor",
      "Copy the diagnostics on the line",
      "Copy the URL under the cursor",
    }, descs)
  end)

  t.it("find turns a function into a copy of its own", function()
    local mine = function() end

    eq(mine, registry.find(mine).text)
  end)

  t.it("find fails on a name that no copy has, and says the name", function()
    local message = t.pcall_err(registry.find, "flename")

    t.matches('pantry.clipboard: no copy is named "flename"', message, true)
  end)
end)
