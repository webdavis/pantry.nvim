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

  local find = function(entries, key)
    for _, entry in ipairs(entries) do
      if entry.key == key then
        return entry
      end
    end
  end

  reader.follow = function(mode, first, count, register)
    local key_table = ports.key_table(mode)
    local keys = { first }
    local entries = key_table.follow(keys)
    local cancel = offer(mode, keys, vim.tbl_map(row, entries))
    local key = ports.read_key()
    if cancel then
      cancel()
    end
    ports.hide()
    if key == "<Esc>" then
      return
    end
    local entry = find(entries, key)
    if entry and entry.mapping and not entry.longer then
      return ports.run(entry.mapping, count, register)
    end
  end

  return reader
end

return M
