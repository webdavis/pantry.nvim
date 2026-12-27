local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local described = function(lhs, mode)
  local desc = n.exec_lua("return vim.fn.maparg(...).desc", lhs, mode, false, true)
  if desc ~= vim.NIL then
    return desc
  end
end

local mapped = function(lhs)
  return n.fn.maparg(lhs, "n") ~= ""
end

local disable = function()
  n.exec_lua([[require("pantry.clipboard").disable()]])
end

local setup = function(opts_source)
  n.exec_lua(("require('pantry.clipboard').setup(%s)"):format(opts_source))
end

t.describe("clipboard keymaps", function()
  Helpers.new_child()

  t.before_each(function()
    n.command("mapclear | xmapclear")
  end)

  t.it("setup maps no key until you list one", function()
    setup("{}")

    eq({}, { described("\\y", "n"), described("\\y", "x"), described("Y", "n"), described("\\yf", "n") })
  end)

  t.it("setup maps each key you list to its copy, in the mode that copy works in", function()
    setup([[{
      keys = {
        ["<leader>yf"] = "filename",
        ["<leader>y"] = "selection",
        Y = "line_end",
        ["<leader>yq"] = { desc = "Copy mine", mode = "x", text = function() end },
      },
    }]])

    eq({ "clipboard: Copy the file name" }, { described("\\yf", "n"), described("\\yf", "x") })
    eq({ "clipboard: Copy the selection exactly as selected" }, { described("\\y", "x"), described("\\y", "n") })
    eq({ "clipboard: Copy to the last non-blank character" }, { described("Y", "n"), described("Y", "x") })
    eq({ "clipboard: Copy mine" }, { described("\\yq", "x"), described("\\ya", "n") })
  end)

  t.it("a key with a list of copies maps each copy in its own mode", function()
    setup([[{ keys = { Y = { "line_end", "selected_lines" }, gy = { "line" } } }]])

    eq({ "clipboard: Copy to the last non-blank character", "clipboard: Copy the whole lines the selection sits in" }, {
      described("Y", "n"),
      described("Y", "x"),
    })
    eq("clipboard: Copy the line", described("gy", "n"))
  end)

  t.it("setup refuses a list with two copies in one mode, or a bad copy in the list, by its full name", function()
    t.matches(
      "pantry.clipboard.keys[Y]: two copies map in mode n",
      t.pcall_err(setup, [[{ keys = { Y = { "line", "word" } } }]]),
      true
    )
    t.matches("pantry.clipboard.keys[Y][2]", t.pcall_err(setup, [[{ keys = { Y = { "line", "flename" } } }]]), true)
    t.matches("pantry.clipboard.keys[Y][2].text", t.pcall_err(setup, [[{ keys = { Y = { "line", {} } } }]]), true)
  end)

  t.it("a copy of your own maps without a desc", function()
    setup([[{ keys = { ["<leader>yq"] = { text = function() end } } }]])

    eq(true, n.fn.maparg("\\yq", "n") ~= "")
  end)

  t.it("a later setup removes the keys it no longer lists and keeps one copy of the rest", function()
    setup([[{ keys = { gy = "line", gz = "line" } }]])

    setup([[{ keys = { gy = "selection" } }]])

    eq({}, { described("gy", "n"), described("gz", "n") })
    eq("clipboard: Copy the selection exactly as selected", described("gy", "x"))
    setup("{ keys = {} }")
    eq(nil, described("gy", "x"))
  end)

  t.it("disable removes the keys setup mapped, leaves your own, and is_enabled reports it", function()
    local is_enabled = function()
      return n.exec_lua([[return require("pantry.clipboard").is_enabled()]])
    end
    setup([[{ keys = { gy = "line", gz = "line" } }]])
    eq(true, is_enabled())
    n.exec_lua([[vim.keymap.set("n", "gz", "<Nop>", { desc = "mine" })]])

    disable()

    eq({ nil, "mine", false }, { described("gy", "n"), described("gz", "n"), is_enabled() })
  end)

  t.it("setup refuses a bad option by its full name before mapping anything", function()
    local refuses = function(opts_source, path)
      t.matches(path, t.pcall_err(setup, opts_source), true)
    end

    refuses("{ keys = { gy = {} } }", "pantry.clipboard.keys[gy].text")
    refuses([[{ keys = { gy = { text = "line" } } }]], "pantry.clipboard.keys[gy].text")
    refuses("{ keys = { gy = { text = function() end, desc = 1 } } }", "pantry.clipboard.keys[gy].desc")
    refuses("{ keys = { gy = { text = function() end, mode = 1 } } }", "pantry.clipboard.keys[gy].mode")
    refuses("{ keys = { gy = false } }", "pantry.clipboard.keys[gy]")
    refuses([[{ keys = "gy" }]], "pantry.clipboard.keys")
    refuses([[{ flash = "off" }]], "pantry.clipboard.flash")
    refuses("{ flash = { timeout = -1 } }", "pantry.clipboard.flash.timeout")
    refuses([[{ flash = { operator = "no" } }]], "pantry.clipboard.flash.operator")
    refuses([[{ flash = { paste = "no" } }]], "pantry.clipboard.flash.paste: expected boolean")
    refuses([[{ keys = { gz = "line", gy = {} } }]], "pantry.clipboard.keys[gy].text")
    eq(nil, described("gz", "n"))
  end)

  t.it("setup rejects false instead of dropping the previous keys", function()
    setup([[{ keys = { gz = "line" } }]])

    local message = t.pcall_err(setup, "false")

    t.matches("pantry.clipboard", message, true)
    eq(true, mapped("gz"))
  end)

  t.it("setup rejects unknown fields by their full path without changing mappings", function()
    setup([[{ keys = { gz = "line" } }]])
    local cases = {
      { "{ falsh = false }", "pantry.clipboard.falsh" },
      { "{ flash = { timout = 10 } }", "pantry.clipboard.flash.timout" },
      { "{ keys = { gy = { text = function() end, mdoe = 'x' } } }", "pantry.clipboard.keys[gy].mdoe" },
    }

    for _, case in ipairs(cases) do
      local message = t.pcall_err(setup, case[1])

      t.matches(case[2], message, true)
      eq(true, mapped("gz"))
    end
  end)

  t.it("disable removes its key under a buffer mapping of the same key", function()
    setup([[{ keys = { gy = "line" } }]])
    n.exec_lua([[vim.keymap.set("n", "gy", "<Nop>", { buffer = 0 })]])

    disable()

    n.exec_lua([[vim.keymap.del("n", "gy", { buffer = 0 })]])
    eq(false, mapped("gy"))
  end)

  t.it("disable removes its key after the leader changes", function()
    setup([[{ keys = { ["<leader>yl"] = "line" } }]])
    n.api.nvim_set_var("mapleader", ",")

    disable()

    eq(false, mapped("<Bslash>yl"))
  end)

  t.it("setup refuses a key that cannot be mapped and keeps the keys it had", function()
    setup([[{ keys = { gz = "line" } }]])
    local refuses = function(keys_source)
      t.matches("pantry.clipboard.keys", t.pcall_err(setup, "{ keys = " .. keys_source .. " }"), true)
      eq(true, mapped("gz"))
    end

    refuses([[{ [1] = "line" }]])
    refuses([[{ [""] = "line" }]])
    refuses([[{ [("a"):rep(51)] = "line" }]])
  end)

  t.it("setup refuses a mode that no mapping has and keeps the keys it had", function()
    setup([[{ keys = { gz = "line" } }]])
    local refuses = function(mode_source)
      local opts_source = ("{ keys = { gy = { text = function() end, mode = %s } } }"):format(mode_source)
      t.matches("pantry.clipboard.keys[gy].mode", t.pcall_err(setup, opts_source), true)
      eq(true, mapped("gz"))
    end

    refuses([["q"]])
    refuses([[{ "n", "nx" }]])
    refuses([[{ "n", 1 }]])
    refuses([[{}]])
  end)

  t.it("setup refuses a name that no copy has by the full name of its key, and says the name", function()
    local message = t.pcall_err(setup, [[{ keys = { ["<leader>yf"] = "flename" } }]])

    t.matches("pantry.clipboard.keys[<leader>yf]", message, true)
    t.matches("flename", message, true)
  end)
end)
