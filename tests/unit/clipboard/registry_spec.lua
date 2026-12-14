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

    eq({ "Copy the file name", mine }, { copies["<leader>yf"][1].desc, copies["<leader>yq"][1] })
  end)

  t.it("resolve gives a key every copy in its list", function()
    local mine = { mode = "o", text = function() end }

    local copies = registry.resolve({ Y = { "line_end", "selected_lines", mine } })

    eq({ "line end", "selected lines", mine }, { copies.Y[1].label, copies.Y[2].label, copies.Y[3] })
  end)

  t.it("shared_mode gives the mode that two copies in a list both map in", function()
    eq(nil, registry.shared_mode({ "line_end", "selected_lines" }))
    eq("x", registry.shared_mode({ "selection", { mode = { "o", "x" }, text = function() end } }))
    eq("n", registry.shared_mode({ "line", "word" }))
    eq("n", registry.shared_mode({ "operator", "line" }))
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

  t.it("find and resolve name a copy by its name, with spaces for underscores", function()
    local resolved = registry.resolve({ gy = "relative_path" })

    eq({ "relative path", "relative path" }, { registry.find("relative_path").label, resolved.gy[1].label })
  end)

  t.it("find turns a function into a copy of its own", function()
    local mine = function() end

    eq(mine, registry.find(mine).text)
  end)

  t.it("the operator has a name for keys, and is not a copy that find runs", function()
    eq({ true, true }, { registry.has("operator"), registry.resolve({ gy = "operator" }).gy[1].operator })
    t.matches('no copy is named "operator"', t.pcall_err(registry.find, "operator"), true)
  end)

  t.it("find fails on a name that no copy has, and says the name", function()
    local message = t.pcall_err(registry.find, "flename")

    t.matches('pantry.clipboard: no copy is named "flename"', message, true)
  end)

  t.it("shared_mode counts a mode that covers others, such as v, an empty mode or !", function()
    local mine = function(mode)
      return { mode = mode, text = function() end }
    end

    eq("x", registry.shared_mode({ "selection", mine("v") }))
    eq("n", registry.shared_mode({ "line", mine("") }))
    eq("i", registry.shared_mode({ mine("!"), mine("i") }))
    eq(nil, registry.shared_mode({ mine("v"), mine("o") }))
  end)
end)
