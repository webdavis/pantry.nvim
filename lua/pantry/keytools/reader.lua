local M = {}

local row = function(entry)
  local record = entry.mapping
  return { key = entry.key, desc = record.desc, kind = "mapping", owner = record.owner }
end

M.new = function(ports)
  local reader = {}

  reader.follow = function(mode, first)
    local keys = ports.key_table(mode)
    local key = first
    ports.show(vim.tbl_map(row, keys.follow({ key })))
    key = ports.read_key()
    if key == "<Esc>" then
      return ports.hide()
    end
  end

  return reader
end

return M
