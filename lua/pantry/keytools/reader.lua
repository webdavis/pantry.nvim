local timing = require("pantry.keytools.timing")

local M = {}

local row = function(entry)
  local record = entry.mapping
  return { key = entry.key, desc = record.desc, kind = "mapping", owner = record.owner }
end

M.new = function(ports)
  local reader = {}

  local offer = function(mode, keys, rows)
    if timing.of(mode, keys, ports.leader()) == "now" then
      ports.show(rows)
      return nil
    end
    return ports.show_after(ports.pause, rows)
  end

  reader.follow = function(mode, first)
    local key_table = ports.key_table(mode)
    local keys = { first }
    local cancel = offer(mode, keys, vim.tbl_map(row, key_table.follow(keys)))
    local key = ports.read_key()
    if cancel then
      cancel()
    end
    if key == "<Esc>" then
      return ports.hide()
    end
  end

  return reader
end

return M
