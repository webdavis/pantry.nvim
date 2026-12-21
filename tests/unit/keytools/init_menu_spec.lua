local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools")
end

local press_prefix = function(key, after)
  vim.wait(1000, function()
    return vim.fn.maparg(key, "n", false, true).desc == "keytools prefix"
  end)
  vim.api.nvim_feedkeys(vim.keycode(after), "n", false)
  vim.fn.maparg(key, "n", false, true).callback()
  vim.api.nvim_feedkeys("", "x", false)
end

local scratch = vim.fn.tempname()
local usage_file = scratch .. "/usage.json"

local next_tick = function()
  local ticked = false
  vim.schedule(function()
    ticked = true
  end)
  vim.wait(1000, function()
    return ticked
  end)
end

t.describe("keytools jar menu", function()
  t.after_each(function()
    make_sut().disable()
    vim.fn.delete(scratch, "rf")
  end)

  t.it("reads the keys after a prefix and runs the mapping they name when the menu is on", function()
    local keytools = make_sut()
    local ran = false
    vim.keymap.set("n", "<C-q>a", function()
      ran = true
    end)
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    vim.api.nvim_exec_autocmds("SafeState", {})

    press_prefix("<C-q>", "a")
    vim.keymap.del("n", "<C-q>a")

    t.eq({ true, "keytools prefix" }, { ran, vim.fn.maparg("<C-q>", "n", false, true).desc })
  end)

  t.it("follows a mapping added after a prefix was read once mappings may have changed", function()
    local keytools = make_sut()
    local ran = {}
    vim.keymap.set("n", "<C-q>a", function()
      ran[#ran + 1] = "a"
    end)
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    vim.api.nvim_exec_autocmds("SafeState", {})
    press_prefix("<C-q>", "a")

    vim.keymap.set("n", "<C-q>b", function()
      ran[#ran + 1] = "b"
    end)
    vim.api.nvim_exec_autocmds("CmdlineLeave", {})
    next_tick()
    press_prefix("<C-q>", "b")
    vim.keymap.del("n", "<C-q>a")
    vim.keymap.del("n", "<C-q>b")

    t.eq({ "a", "b" }, ran)
  end)

  t.it("opens the menu of a prefix a late plugin creates on its first press", function()
    local keytools = make_sut()
    local ran = false
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    next_tick()

    vim.keymap.set("n", "Qa", function()
      ran = true
    end)
    vim.api.nvim_exec_autocmds("User", { pattern = "LatePlugin" })
    press_prefix("Q", "a")
    vim.keymap.del("n", "Qa")

    t.eq(true, ran)
  end)

  t.it("opens the menu of every key with g? while the menu is on, and drops that key when switched off", function()
    local keytools = make_sut()
    keytools.setup({ menu = true, usage = { file = usage_file } })
    local set = vim.fn.maparg("g?", "n", false, true).desc

    keytools.disable()

    t.eq({ "keytools: all keys", "" }, { set, vim.fn.maparg("g?", "n") })
  end)
end)
