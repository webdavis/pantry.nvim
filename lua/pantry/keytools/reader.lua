local timing = require("pantry.keytools.timing")

local M = {}

local find = function(entries, key)
  for _, entry in ipairs(entries) do
    if entry.key == key then
      return entry
    end
  end
end

local neovims_own = function(record)
  return record.id == nil
end

local with = function(keys, key)
  local longer = { unpack(keys) }
  longer[#longer + 1] = key
  return longer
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

  reader.follow = function(mode, first, count, register)
    local key_table = ports.key_table(mode)

    local row = function(keys, entry)
      local record = entry.mapping or {}
      local kind = not entry.mapping and "group" or entry.longer and "both" or "mapping"
      local count_under = entry.longer and #key_table.follow(with(keys, entry.key)) or nil
      return { key = entry.key, desc = record.desc, kind = kind, count = count_under, owner = record.owner }
    end

    local keys, pending = { first }, nil
    while true do
      local entries = key_table.follow(keys)
      local cancel = offer(
        mode,
        keys,
        vim.tbl_map(function(entry)
          return row(keys, entry)
        end, entries)
      )
      local key = ports.read_key()
      if cancel then
        cancel()
      end
      if key == "<Esc>" or key == "<BS>" and #keys == 1 then
        return ports.hide()
      end
      local entry = find(entries, key)
      if key == "<BS>" and not entry then
        keys = { unpack(keys, 1, #keys - 1) }
        if pending and #pending.keys > #keys then
          pending = nil
        end
      elseif not entry then
        ports.hide()
        if not pending then
          return ports.pass(with(keys, key), count, register)
        end
        local after = { unpack(keys, #pending.keys + 1) }
        if key ~= "<CR>" or #after > 0 then
          after[#after + 1] = key
        end
        return ports.run(pending, count, register, nil, #after > 0 and after or nil)
      elseif entry.mapping and not entry.longer then
        ports.hide()
        if neovims_own(entry.mapping) then
          return ports.pass(with(keys, key), count, register)
        end
        return ports.run(entry.mapping, count, register)
      else
        keys = with(keys, key)
        if entry.mapping and not neovims_own(entry.mapping) then
          pending = entry.mapping
        end
      end
    end
  end

  return reader
end

return M
