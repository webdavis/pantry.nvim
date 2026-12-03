local M = {}

M.new = function(path, fs)
  local memory = {}

  memory.load = function()
    local file = fs.open(path, "r")
    if not file then
      return {}
    end
    local decoded, heights = pcall(vim.json.decode, file:read("*a"))
    file:close()
    return decoded and type(heights) == "table" and heights or {}
  end

  memory.save = function(heights)
    fs.mkdir(vim.fs.dirname(path))
    local file = assert(fs.open(path, "w"))
    file:write(vim.json.encode(heights))
    file:close()
  end

  return memory
end

return M
