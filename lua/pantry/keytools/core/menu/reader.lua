local entries_of = require("pantry.keytools.core.menu.entries")
local every_key = require("pantry.keytools.core.menu.every_key")
local menu_rows = require("pantry.keytools.core.menu.menu_rows")
local menu_view = require("pantry.keytools.core.menu.menu_view")
local names_of = require("pantry.keytools.core.menu.names")
local offer_of = require("pantry.keytools.core.menu.offer")

local M = {}

local with = function(keys, key)
  local longer = { unpack(keys) }
  longer[#longer + 1] = key
  return longer
end

local OBJECTS = { i = true, a = true }

local with_objects = function(rows, entries)
  for _, row in ipairs(rows) do
    local mapping = row.kind == "mapping" and entries_of.find(entries, row.key).mapping
    row.object = mapping and mapping.mode == "o" and mapping or nil
  end
end

M.new = function(ports)
  local reader = {}

  local run = function(record, ...)
    ports.used(record)
    return ports.run(record, ...)
  end

  local offer = offer_of.new(ports)
  local groups = ports.groups or {}
  local named = names_of.new(groups, ports.icons or {})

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

    local keys, pending, view, listed = { first }, nil, menu_view.new(), nil
    local top = #keys
    local name_of = function(typed, mapping)
      local leader = #typed == 1 and typed[1] == ports.leader() and "leader"
      return groups[table.concat(typed)] or leader or mapping and mapping.desc or nil
    end
    local names = { [0] = "all keys", first and name_of(keys) }

    local before = function(record)
      if after_operator and record.mode ~= mode then
        return { unpack(keys, 1, after_operator) }
      end
    end

    local choices_after = function(entry, key)
      local ends = not entry or entry.mapping and not entry.longer and entries_of.neovims_own(entry.mapping)
      if ends and not pending and not ports.replaying() and not ports.waiting() then
        listed = ports.choices(mode, with(keys, key))
      end
      return listed
    end

    after_operator = entries_of.operator(entries_of.find(key_table.follow({}), first)) and 1 or nil
    while true do
      local entries = listed or follow(keys)
      local rows = listed or named(keys, menu_rows.of(keys, entries, follow, ports.usage, ports.order))
      rows = #keys == 0 and view.filter and every_key.rows(follow) or rows
      if after_operator and #keys == after_operator + 1 and OBJECTS[keys[#keys]] then
        with_objects(rows, entries)
      end
      view.sticky = ports.sticky[table.concat(keys)]
      local cancel = offer(mode, keys, rows, names[#keys], view)
      local key = ports.read_key()
      if cancel then
        cancel()
      end
      local entry = entries_of.find(entries, key)
      if view.press(key, entry) then
      elseif key == "<Esc>" or key == "<BS>" and #keys == top then
        return ports.hide()
      elseif key == "<BS>" and not entry then
        view, listed = menu_view.new(), nil
        keys = { unpack(keys, 1, #keys - 1) }
        if pending and #pending.keys > #keys then
          pending = nil
        end
        if after_operator and after_operator > #keys then
          after_operator = nil
        end
      elseif listed and not entry then
        return ports.hide()
      elseif listed then
        ports.hide()
        return ports.pass(entry.feed)
      elseif choices_after(entry, key) then
        keys, view = with(keys, key), menu_view.new()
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
        if ports.sticky[table.concat(keys)] then
          ports.again(keys)
        end
        if entries_of.neovims_own(entry.mapping) then
          return ports.pass(with(keys, key), count, register)
        end
        return run(entry.mapping, count, register, before(entry.mapping))
      else
        keys, view = with(keys, key), menu_view.new()
        names[#keys] = name_of(keys, entry.mapping)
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
