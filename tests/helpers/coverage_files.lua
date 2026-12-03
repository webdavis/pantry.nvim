local M = {}

M.new = function()
  local files = {}
  local reads = {}
  local revision = 0
  return {
    write = function(path, text, stamp)
      revision = revision + 1
      files[path] = { text, stamp, revision }
    end,
    read = function(path, done)
      reads[path] = (reads[path] or 0) + 1
      done(unpack(files[path] or {}))
    end,
    revision = function(path)
      return files[path] and files[path][3]
    end,
    reads_of = function(path)
      return reads[path] or 0
    end,
  }
end

return M
