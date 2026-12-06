local t = require("test.testutil")
local buffer_text = require("pantry.yamlect.buffer_text")

local function make_sut(format, eol)
  return buffer_text.new({
    nvim_buf_line_count = function()
      return 2
    end,
    nvim_buf_get_offset = function()
      return 21
    end,
    nvim_buf_get_lines = function()
      return { "local is = ...", "return {}" }
    end,
  }, { { fileformat = format, endofline = eol, fileencoding = "" } }, vim.iconv)
end

t.describe("yamlect buffer text", function()
  t.it("serializes the original CRLF line endings", function()
    local read = make_sut("dos", true)

    t.eq("local is = ...\r\nreturn {}\r\n", read(1))
  end)

  t.it("does not add a missing final newline", function()
    local read = make_sut("unix", false)

    t.eq("local is = ...\nreturn {}", read(1))
  end)
end)
