local t = require("test.testutil")
local Memory = require("pantry.sticky-context.read.memory")

local PATH = "/state/sticky-context.json"

t.describe("sticky-context memory", function()
  local make_sut = function(stored)
    local files = { [PATH] = vim.json.encode(stored) }
    local close = function()
      return true
    end
    local write = function()
      return nil, "disk is full"
    end
    return Memory.new(PATH, {
      mkdir = function() end,
      open = function(path)
        return {
          read = function()
            return files[path]
          end,
          close = close,
        }
      end,
      mkstemp = function()
        local temporary = PATH .. ".temporary"
        files[temporary] = ""
        return 1, temporary
      end,
      write = write,
      close = close,
      rename = function(from, to)
        files[to], files[from] = files[from], nil
        return true
      end,
      unlink = function(path)
        files[path] = nil
      end,
    })
  end

  t.it("keeps the previous heights if writing the new heights fails", function()
    local original = { ["/work/a.lua"] = 2 }
    local sut = make_sut(original)

    sut.save({ ["/work/a.lua"] = 3 })

    t.eq(original, sut.load())
  end)
end)
