local entries_of = require("pantry.keytools.entries")
local order = require("pantry.keytools.order")
local timing = require("pantry.keytools.timing")

local M = {}

local with = function(keys, key)
  local longer = { unpack(keys) }
  longer[#longer + 1] = key
  return longer
end

M.new = function(ports)
  local reader = {}

  local run = function(record, ...)
    ports.used(record)
    return ports.run(record, ...)
  end

  local offer = function(mode, keys, rows)
    if ports.replaying() then
      return nil
    end
    if timing.of(mode, keys, ports.leader()) == "pause" then
      return ports.show_after(ports.pause, rows)
    end
    if ports.waiting() then
      return nil
    end
    if ports.settle > 0 then
      return ports.show_after(ports.settle, rows)
    end
    ports.show(rows)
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
      return entries_of.merged(entries, pending_table.follow({ unpack(keys, after_operator + 1) }))
    end

    local function reached(keys, entry, found)
      found[#found + 1] = entry.mapping
      local longer = with(keys, entry.key)
      for _, below in ipairs(entry.longer and follow(longer) or {}) do
        reached(longer, below, found)
      end
      return found
    end

    local row = function(keys, entry)
      local record = entry.mapping or {}
      local kind = not entry.mapping and "group" or entry.longer and "both" or "mapping"
      local count_under = entry.longer and #follow(with(keys, entry.key)) or nil
      local used = ports.usage(reached(keys, entry, {}))
      return {
        key = entry.key,
        desc = record.desc,
        kind = kind,
        count = count_under,
        owner = record.owner,
        group = used.group,
        uses = used.uses,
      }
    end

    local keys, pending = { first }, nil

    local before = function(record)
      if after_operator and record.mode ~= mode then
        return { unpack(keys, 1, after_operator) }
      end
    end

    after_operator = entries_of.operator(entries_of.find(key_table.follow({}), first)) and 1 or nil
    while true do
      local entries = follow(keys)
      local cancel = offer(
        mode,
        keys,
        order.rows(
          vim.tbl_map(function(entry)
            return row(keys, entry)
          end, entries),
          ports.order
        )
      )
      local key = ports.read_key()
      if cancel then
        cancel()
      end
      if key == "<Esc>" or key == "<BS>" and #keys == 1 then
        return ports.hide()
      end
      local entry = entries_of.find(entries, key)
      if key == "<BS>" and not entry then
        keys = { unpack(keys, 1, #keys - 1) }
        if pending and #pending.keys > #keys then
          pending = nil
        end
        if after_operator and after_operator > #keys then
          after_operator = nil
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
        return run(pending, count, register, typed_before, #after > 0 and after or nil)
      elseif entry.mapping and not entry.longer then
        ports.hide()
        if entries_of.neovims_own(entry.mapping) then
          return ports.pass(with(keys, key), count, register)
        end
        return run(entry.mapping, count, register, before(entry.mapping))
      else
        keys = with(keys, key)
        if entries_of.operator(entry) then
          after_operator = #keys
        end
        if entry.mapping and not entries_of.neovims_own(entry.mapping) then
          pending = entry.mapping
        end
      end
    end
  end

  return reader
end

return M
