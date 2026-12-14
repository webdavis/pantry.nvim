local t = require("test.testutil")

local values = require("pantry.keytools.core.values")

local header_of = function(groups)
  local header
  local menu = require("pantry.keytools.core.menu.prefix_menu").new({
    records = function()
      return {}
    end,
    typed = function(written)
      return written
    end,
    buffer = function()
      return 1
    end,
    layout = {
      of = function(_, _, name)
        header = name
        return { page = 0 }
      end,
    },
    values = values.new({
      registers = function()
        return { { name = "a", text = "word" } }
      end,
    }),
    read_key_after = function(_, work)
      work()
      return "<Esc>"
    end,
    waiting = function()
      return false
    end,
    show = function() end,
    hide = function() end,
    replaying = function()
      return false
    end,
    leader = function()
      return " "
    end,
  }, { groups = groups, icons = {}, exclude = {}, pause = 0, settle = 0, order = {} })

  menu.follow("n", '"')
  return header
end

t.describe("keytools prefix menu names", function()
  t.it("names a menu of live values itself, unless the user names its prefix", function()
    t.eq({ "registers", "clipboard" }, { header_of({}), header_of({ ['"'] = "clipboard" }) })
  end)
end)
