local t = require("test.testutil")
local Watcher = require("pantry.autoreload.watcher")

local BUF = 7

local make_sut = function(file)
  local state = "same"
  local on_change
  local checks = {}
  local disk = {
    watch = function() end,
    state = function()
      return state
    end,
  }
  local sut = Watcher.new(disk, {
    new_watcher = function()
      return {
        start = function(_, _, _, callback)
          on_change = callback
          return true
        end,
      }
    end,
    schedule = function(callback)
      callback()
    end,
    path = function()
      return "/notes/today.txt"
    end,
    loaded = function()
      return true
    end,
    modified = function()
      return false
    end,
    native = function()
      return file.native
    end,
    checktime = function(buf)
      checks[#checks + 1] = buf
    end,
  })
  local changed = function()
    state = "changed"
    on_change()
  end
  return sut, changed, checks
end

t.describe("autoreload watcher", function()
  t.it("an in-place write is left to Neovim when it watches the file", function()
    local sut, changed, checks = make_sut({ native = true })
    sut.watch(BUF)

    changed()

    t.eq({}, checks)
  end)

  t.it("a file that came back is left to Neovim again after checking it once", function()
    local sut, changed, checks = make_sut({ native = true })
    sut.watch(BUF)
    sut.gone(BUF)

    changed()
    changed()

    t.eq({ BUF }, checks)
  end)
end)
