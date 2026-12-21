local t = require("test.testutil")

local input = require("pantry.keytools.adapters.input")
local popup = require("pantry.keytools.adapters.popup")

local make_sut = function()
  return require("pantry.keytools")
end

local usage_file = vim.fn.tempname() .. "/usage.json"
local real = { show = popup.show, waiting = input.waiting }
local shown

local values_shown = function()
  vim.wait(1000, function()
    return vim.fn.maparg("<C-q>", "n", false, true).desc == "keytools prefix"
  end)
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
  vim.fn.maparg("<C-q>", "n", false, true).callback()
  vim.api.nvim_feedkeys("", "x", false)
  return shown
end

local on = function()
  return true
end

t.describe("keytools jar toggles added by a plugin", function()
  t.before_each(function()
    shown = {}
    popup.show = function(layout)
      for _, row in ipairs(layout.rows) do
        local key, value
        for _, chunk in ipairs(row) do
          key = chunk[2] == "KeytoolsKey" and chunk[1] or key
          value = chunk[2] == "KeytoolsTaken" and chunk[1] or value
        end
        shown[#shown + 1] = value and key .. " " .. value or nil
      end
    end
    input.waiting = function()
      return false
    end
    vim.keymap.set("n", "<C-q>w", "<Nop>")
    vim.keymap.set("n", "<C-q>s", "<Nop>")
  end)

  t.after_each(function()
    make_sut().disable()
    popup.show, input.waiting = real.show, real.waiting
    vim.keymap.del("n", "<C-q>w")
    vim.keymap.del("n", "<C-q>s")
  end)

  t.it("shows the state of toggles registered before and after setup", function()
    local keytools = make_sut()

    keytools.toggle("<C-q>w", on)
    keytools.setup({ menu = true, pause = 0, settle = 0, usage = { file = usage_file } })
    keytools.toggle("<C-q>s", on)
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ "s on", "w on" }, values_shown())
  end)

  t.it("rejects a toggle whose state is not a function, naming its key, while the jar is off", function()
    local problem = select(2, pcall(make_sut().toggle, "<C-q>w", true))

    t.eq(true, problem:find("pantry.keytools.toggles.<C-q>w: expected function", 1, true) ~= nil)
  end)
end)
