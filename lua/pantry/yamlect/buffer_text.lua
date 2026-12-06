local project_text = require("pantry.yamlect.project_text")

local M = {}
local newlines = { unix = "\n", dos = "\r\n", mac = "\r" }

M.new = function(api, bo, iconv)
  return function(buf)
    local options = bo[buf]
    local count = api.nvim_buf_line_count(buf)
    local size = api.nvim_buf_get_offset(buf, count)
    if size > project_text.limit then
      return nil, project_text.too_large
    end
    local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
    if options.endofline and size > 0 then
      lines[#lines + 1] = ""
    end
    local text = table.concat(lines, newlines[options.fileformat])
    local encoding = options.fileencoding
    if encoding == "" or encoding == "utf-8" then
      if options.bomb then
        text = "\239\187\191" .. text
      end
    else
      text = iconv(options.bomb and "\239\187\191" .. text or text, "utf-8", encoding)
      if not text then
        return nil, "could not encode the rules buffer as " .. encoding
      end
    end
    if #text > project_text.limit then
      return nil, project_text.too_large
    end
    return text
  end
end

return M
