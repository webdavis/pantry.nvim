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

local operator = function(entry)
  return entry ~= nil and entry.mapping ~= nil and neovims_own(entry.mapping) and entry.mapping.arg == "motion"
end

local merged = function(entries, more)
  local all, by_key = {}, {}
  for _, entry in ipairs(vim.list_extend({ unpack(entries) }, more)) do
    local seen = by_key[entry.key]
    if seen then
      seen.mapping, seen.longer = seen.mapping or entry.mapping, seen.longer or entry.longer
    else
      by_key[entry.key] = { key = entry.key, mapping = entry.mapping, longer = entry.longer }
      all[#all + 1] = by_key[entry.key]
    end
  end
  table.sort(all, function(a, b)
    return a.key < b.key
  end)
  return all
end

local with = function(keys, key)
  local longer = { unpack(keys) }
  longer[#longer + 1] = key
  return longer
end

M.new = function(ports)
  local reader = {}

  local offer = function(mode, keys, rows)
    if ports.replaying() then
      return nil
    end
    if timing.of(mode, keys, ports.leader()) == "now" then
      ports.show(rows)
      return nil
    end
    return ports.show_after(ports.pause, rows)
  end

  reader.follow = function(mode, first, count, register)
    if mode ~= "n" then
      count, register = nil, nil
    end
    local key_table, pending_table = ports.key_table(mode), nil
    local after_operator

    local follow = function(keys)
      local entries = key_table.follow(keys)
      if not after_operator then
        return entries
      end
      pending_table = pending_table or ports.key_table("o")
      return merged(entries, pending_table.follow({ unpack(keys, after_operator + 1) }))
    end

    local row = function(keys, entry)
      local record = entry.mapping or {}
      local kind = not entry.mapping and "group" or entry.longer and "both" or "mapping"
      local count_under = entry.longer and #follow(with(keys, entry.key)) or nil
      return { key = entry.key, desc = record.desc, kind = kind, count = count_under, owner = record.owner }
    end

    local keys, pending = { first }, nil

    local before = function(record)
      if after_operator and record.mode ~= mode then
        return { unpack(keys, 1, after_operator) }
      end
    end

    after_operator = operator(find(key_table.follow({}), first)) and 1 or nil
    while true do
      local entries = follow(keys)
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
        local typed_before = before(pending)
        local after = { unpack(keys, #(typed_before or {}) + #pending.keys + 1) }
        if key ~= "<CR>" or #after > 0 then
          after[#after + 1] = key
        end
        return ports.run(pending, count, register, typed_before, #after > 0 and after or nil)
      elseif entry.mapping and not entry.longer then
        ports.hide()
        if neovims_own(entry.mapping) then
          return ports.pass(with(keys, key), count, register)
        end
        return ports.run(entry.mapping, count, register, before(entry.mapping))
      else
        keys = with(keys, key)
        if operator(entry) then
          after_operator = #keys
        end
        if entry.mapping and not neovims_own(entry.mapping) then
          pending = entry.mapping
        end
      end
    end
  end

  return reader
end

return M
