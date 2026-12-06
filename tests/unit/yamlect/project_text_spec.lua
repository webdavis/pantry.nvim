local t = require("test.testutil")
local project_text = require("pantry.yamlect.project_text")

local function make_sut(kind, text, size)
  return project_text.new({
    constants = { O_NONBLOCK = 4 },
    fs_open = function()
      return 9
    end,
    fs_fstat = function()
      return { type = kind, size = size or #text }
    end,
    fs_read = function()
      return text
    end,
    fs_close = function()
      return true
    end,
  })
end

t.describe("yamlect project byte reads", function()
  t.it("cannot read a non-regular file as rules", function()
    local read = make_sut("fifo", "return {}")

    local text, problem = read("/project/.yamlect.lua")

    t.eq(nil, text)
    t.matches("not a regular file", problem)
  end)

  t.it("rejects a read when the file grew after its size was checked", function()
    local read = make_sut("file", "return {}", 3)

    local text, problem = read("/project/.yamlect.lua")

    t.eq(nil, text)
    t.matches("changed while being read", problem)
  end)
end)
