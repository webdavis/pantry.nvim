local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools")
end

local mapped = {}

local press_prefix = function(key, after)
  vim.wait(1000, function()
    return vim.fn.maparg(key, "n", false, true).desc == "keytools prefix"
  end)
  vim.api.nvim_feedkeys(vim.keycode(after), "n", false)
  vim.fn.maparg(key, "n", false, true).callback()
  vim.api.nvim_feedkeys("", "x", false)
end

local map = function(lhs, rhs, desc)
  vim.keymap.set("t", lhs, rhs, { desc = desc })
  mapped[lhs] = true
end

local scratch = vim.fn.tempname()
local usage_file = scratch .. "/usage.json"

t.describe("keytools jar usage", function()
  t.after_each(function()
    make_sut().disable()
    vim.fn.delete(scratch, "rf")
    for lhs in pairs(mapped) do
      vim.keymap.del("t", lhs)
    end
    mapped = {}
  end)

  t.it("writes the uses of the mappings the menu ran to the usage file when it is disabled", function()
    local keytools = make_sut()
    vim.keymap.set("n", "<C-q>a", function() end)
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    vim.api.nvim_exec_autocmds("SafeState", {})
    press_prefix("<C-q>", "a")
    press_prefix("<C-q>", "a")
    vim.keymap.del("n", "<C-q>a")

    keytools.disable()

    t.eq({ ["n <C-Q>a"] = { [os.date("%Y-%m-%d")] = 2 } }, require("pantry.keytools.adapters.store").read(usage_file))
  end)

  t.it("writes the uses of the mappings the menu ran when Neovim exits", function()
    local keytools = make_sut()
    vim.keymap.set("n", "<C-q>a", function() end)
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    vim.api.nvim_exec_autocmds("SafeState", {})
    press_prefix("<C-q>", "a")
    vim.keymap.del("n", "<C-q>a")

    vim.api.nvim_exec_autocmds("VimLeavePre", { group = "pantry.keytools.exit" })

    t.eq({ ["n <C-Q>a"] = { [os.date("%Y-%m-%d")] = 1 } }, require("pantry.keytools.adapters.store").read(usage_file))
  end)

  t.it("raises nothing at exit or on disable when the usage file cannot be written", function()
    local keytools = make_sut()
    vim.fn.mkdir(scratch, "p")
    vim.fn.writefile({}, scratch .. "/plain")
    vim.keymap.set("n", "<C-q>a", function() end)
    keytools.setup({ menu = true, pause = 0, usage = { file = scratch .. "/plain/usage.json" } })
    vim.api.nvim_exec_autocmds("SafeState", {})
    press_prefix("<C-q>", "a")
    vim.keymap.del("n", "<C-q>a")

    local at_exit = pcall(vim.api.nvim_exec_autocmds, "VimLeavePre", { group = "pantry.keytools.exit" })

    t.eq({ true, true }, { at_exit, (pcall(keytools.disable)) })
  end)

  t.it("lists every mapping with its group and uses", function()
    local keytools = make_sut()
    local today = os.date("%Y-%m-%d")
    require("pantry.keytools.adapters.store").write(usage_file, { ["t <C-Q>u"] = { [today] = 6 } })
    map("<C-q>u", "u", "Used")
    map("<C-q>n", "n", "Never")
    keytools.setup({ modes = { "t" }, usage = { file = usage_file } })

    local found = vim.tbl_filter(function(key)
      return vim.startswith(key.keys, "<C-Q>")
    end, keytools.usage(0))

    t.eq({
      { mode = "t", keys = "<C-Q>n", desc = "Never", group = "never", uses = 0 },
      { mode = "t", keys = "<C-Q>u", desc = "Used", group = "most", uses = 6 },
    }, found)
  end)
end)
