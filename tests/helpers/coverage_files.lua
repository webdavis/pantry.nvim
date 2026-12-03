local M = {}

M.new = function()
  local files = {}
  local reads = {}
  return {
    write = function(path, text, stamp)
      files[path] = { text, stamp }
    end,
    read = function(path, done)
      reads[path] = (reads[path] or 0) + 1
      done(unpack(files[path] or {}))
    end,
    stamp = function(path)
      return files[path] and files[path][2]
    end,
    reads_of = function(path)
      return reads[path] or 0
    end,
  }
end

return M
