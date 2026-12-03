local M = {}

M.new = function()
  local files = {}
  return {
    write = function(path, text, stamp)
      files[path] = { text, stamp }
    end,
    read = function(path, done)
      done(unpack(files[path] or {}))
    end,
  }
end

return M
