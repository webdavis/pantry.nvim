local t = require("test.testutil")

local registers = require("pantry.keytools.adapters.registers")
local marks = require("pantry.keytools.adapters.marks")
local popup = require("pantry.keytools.adapters.popup")

local make_sut = function()
  return require("pantry.keytools")
end

local LINES = { "one", "two", "three", "four" }
local usage_file = vim.fn.tempname() .. "/usage.json"
local real = { registers = registers.list, marks = marks.list, show = popup.show }

local worked_out
local spy = function(name)
  return function(...)
    worked_out[#worked_out + 1] = name
    return real[name](...)
  end
end

local typed = function(keys)
  vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false)
end

local outcome = function(run)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(buffer)
  vim.api.nvim_buf_set_lines(buffer, 0, -1, true, LINES)
  vim.api.nvim_buf_set_mark(buffer, "a", 3, 0, {})
  vim.fn.setreg("a", "pasted")
  vim.api.nvim_exec_autocmds("SafeState", {})
  run()
  local result = {
    lines = vim.api.nvim_buf_get_lines(buffer, 0, -1, true),
    cursor = vim.api.nvim_win_get_cursor(0),
    register = vim.fn.getreg("a"),
  }
  vim.cmd.stopinsert()
  vim.api.nvim_buf_delete(buffer, { force = true })
  return result
end

local with_and_without_the_jar = function(run)
  local without = outcome(run)
  make_sut().setup({ menu = true, usage = { file = usage_file } })
  return outcome(run), without
end

t.describe("keytools jar with the keys of live values", function()
  t.before_each(function()
    worked_out = {}
    registers.list, marks.list, popup.show = spy("registers"), spy("marks"), spy("show")
  end)

  t.after_each(function()
    make_sut().disable()
    registers.list, marks.list, popup.show = real.registers, real.marks, real.show
    vim.fn.setreg("a", "")
    vim.api.nvim_exec_autocmds("SafeState", { group = "matchparen" })
  end)

  t.it("pastes a register typed fast as Neovim does, working nothing out and drawing nothing", function()
    local with, without = with_and_without_the_jar(function()
      typed('"ap')
    end)

    t.eq({ without, {} }, { with, worked_out })
  end)

  t.it("jumps to a mark typed fast as Neovim does, working nothing out and drawing nothing", function()
    local with, without = with_and_without_the_jar(function()
      typed("'a")
    end)

    t.eq({ without, {} }, { with, worked_out })
  end)

  t.it("inserts a register after ctrl-r typed fast as Neovim does, working nothing out", function()
    local with, without = with_and_without_the_jar(function()
      typed("A <C-R>a<Esc>")
    end)

    t.eq({ without, {} }, { with, worked_out })
  end)

  t.it("replays a macro of registers and marks as Neovim does", function()
    local with, without = with_and_without_the_jar(function()
      vim.fn.setreg("q", "\"ap'a\"ap")
      typed("@q")
    end)

    t.eq({ without, {} }, { with, worked_out })
  end)

  t.it("runs registers and marks inside :normal as Neovim does", function()
    local with, without = with_and_without_the_jar(function()
      vim.cmd("normal \"ap'a`a\"ap")
    end)

    t.eq({ without, {} }, { with, worked_out })
  end)

  t.it("repeats a paste from a register with the dot as Neovim does", function()
    local with, without = with_and_without_the_jar(function()
      typed('"apj.')
    end)

    t.eq(without, with)
  end)

  t.it("deletes into a register with an operator and a count as Neovim does", function()
    local with, without = with_and_without_the_jar(function()
      typed('"a3dd')
    end)

    t.eq(without, with)
  end)
end)
