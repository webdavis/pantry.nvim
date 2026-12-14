local t = require("test.testutil")

local make_sut = function(held)
  local asked = {}
  local exists = function(entry, path)
    asked[#asked + 1] = entry.name .. " " .. path
    return held[entry.name .. " " .. path] == true
  end
  return require("pantry.packtools.core.modules").new(exists), asked
end

local entries = { { name = "flash.nvim" }, { name = "telescope.nvim" } }

t.describe("packtools modules", function()
  t.it("names the plugin whose lua folder holds the module's first name as a file", function()
    local modules = make_sut({ ["flash.nvim lua/flash.lua"] = true })

    local owner = modules.owner(entries, "flash.jump.target")

    t.eq("flash.nvim", owner.name)
  end)

  t.it("names the plugin whose lua folder holds the module's first name as a folder without an init file", function()
    local modules = make_sut({ ["telescope.nvim lua/telescope/"] = true })

    local owner = modules.owner(entries, "telescope._extensions")

    t.eq("telescope.nvim", owner.name)
  end)

  t.it("asks the plugins in list order and stops at the first that holds the module", function()
    local modules, asked = make_sut({ ["flash.nvim lua/shared/"] = true, ["telescope.nvim lua/shared/"] = true })

    local owner = modules.owner(entries, "shared")

    t.eq({ "flash.nvim", { "flash.nvim lua/shared.lua", "flash.nvim lua/shared/" } }, { owner.name, asked })
  end)

  t.it("asks no plugin again for a first name that none holds", function()
    local modules, asked = make_sut({})

    modules.owner(entries, "nobody")
    local owner = modules.owner(entries, "nobody.else")

    t.eq({ nil, 4 }, { owner, #asked })
  end)
end)
