local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local conflict = { "a", "<<<<<<< HEAD", "b", ">>>>>>> branch" }

local loaded = function(names)
  return n.exec_lua([[return vim.tbl_map(function(name) return package.loaded[name] ~= nil end, ...)]], names)
end

t.describe("jumps setup", function()
  Helpers.new_child()

  t.it("pantry.setup turns jumps on", function()
    n.exec_lua([[require("pantry").setup({ jumps = {} })]])
    j.open("text", conflict)
    j.at(1)
    eq(2, j.press("]n"))
  end)

  t.it("setup loads no motion until a key is pressed, and the key then moves", function()
    local motions = { "pantry.blocks", "pantry.jumps.conflicts", "pantry.jumps.files", "pantry.jumps.textobjects" }
    n.exec_lua([[require("pantry.jumps").setup()]])
    local at_setup = loaded(motions)
    j.open("text", conflict)
    j.at(1)

    eq({ { false, false, false, false }, 2 }, { at_setup, j.press("]n") })
  end)

  t.it("a key set to false keeps Neovim's meaning", function()
    n.exec_lua([[require("pantry.jumps").setup({ keys = { ["]n"] = false } })]])
    j.open("text", conflict)
    j.at(1)
    eq(1, j.press("]n"))
  end)

  t.it("a key set to false leaves its partner on", function()
    n.exec_lua([[require("pantry.jumps").setup({ keys = { ["]n"] = false } })]])
    j.open("text", conflict)
    j.at(4)
    eq(2, j.press("[n"))
  end)

  t.it("a key that moves by itself turns off the same way", function()
    n.exec_lua([[require("pantry.jumps").setup({ keys = { ["]P"] = false } })]])
    eq("", n.fn.maparg("]P", "n"))
    eq(true, n.fn.maparg("[P", "n") ~= "")
  end)

  t.it("checkhealth pantry lists jumps, which loads the health report only when asked", function()
    n.exec_lua([[require("pantry").setup({ jumps = {} })]])
    local at_setup = loaded({ "vim.health", "pantry.git_health" })
    n.command("checkhealth pantry")
    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq({ { false, false }, true }, { at_setup, report:find("jumps is on", 1, true) ~= nil })
  end)

  t.it("checkhealth pantry warns that ]f stops skipping ignored files without git", function()
    n.exec_lua([[require("pantry").setup({ jumps = {} })]])
    n.exec_lua([[vim.env.PATH = ""]])

    n.command("checkhealth pantry")

    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("git is not installed. ]f and [f do not skip files that git ignores.", 1, true) ~= nil)
  end)

  t.it("checkhealth pantry skips the git check when ]f and [f are turned off", function()
    n.exec_lua([[require("pantry").setup({ jumps = { keys = { ["]f"] = false, ["[f"] = false } } })]])
    n.exec_lua([[vim.env.PATH = ""]])

    n.command("checkhealth pantry")

    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq({ true, false }, { report:find("jumps is on", 1, true) ~= nil, report:find("git", 1, true) ~= nil })
  end)

  t.it("a later setup removes a key it turns off, and disable() removes the rest", function()
    n.exec_lua([[require("pantry.jumps").setup()]])
    n.exec_lua([[require("pantry.jumps").setup({ keys = { ["]n"] = false } })]])
    eq({ "", true }, { n.fn.maparg("]n", "n"), n.fn.maparg("[n", "n") ~= "" })
    eq(true, n.exec_lua([[return require("pantry.jumps").is_enabled()]]))
    n.exec_lua([[require("pantry.jumps").disable()]])
    eq({ "", "" }, { n.fn.maparg("[n", "n"), n.fn.maparg("]m", "x") })
    eq(false, n.exec_lua([[return require("pantry.jumps").is_enabled()]]))
  end)

  t.it("setup() names a keys option of the wrong type", function()
    t.matches(
      'pantry%.jumps%.keys%["%]n"%]: expected boolean, got number',
      t.pcall_err(n.exec_lua, [[require("pantry.jumps").setup({ keys = { ["]n"] = 0 } })]])
    )
  end)
end)
