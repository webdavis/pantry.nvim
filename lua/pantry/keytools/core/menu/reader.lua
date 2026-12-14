local ending_of = require("pantry.keytools.core.menu.ending")
local entries_of = require("pantry.keytools.core.menu.entries")
local level_rows = require("pantry.keytools.core.menu.level_rows")
local menu_view = require("pantry.keytools.core.menu.menu_view")
local offer_of = require("pantry.keytools.core.menu.offer")

local M = {}

local with = function(keys, key)
  local longer = { unpack(keys) }
  longer[#longer + 1] = key
  return longer
end

M.new = function(ports)
  local reader = {}

  local offer = offer_of.new(ports)
  local ending = ending_of.new(ports)
  local rows_of = level_rows.new(ports)
  local groups = ports.groups or {}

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

    local at = function()
      return {
        keys = keys,
        pending = pending,
        count = count,
        register = register,
        before = function(record)
          if after_operator and record.mode ~= mode then
            return { unpack(keys, 1, after_operator) }
          end
        end,
      }
    end

    local choices_after = function(key)
      if not pending and not ports.replaying() and not ports.waiting() then
        listed = ports.choices(mode, with(keys, key))
      end
      return listed
    end

    after_operator = entries_of.operator(entries_of.find(key_table.follow({}), first)) and 1 or nil
    while true do
      local entries = listed or follow(keys)
      local rows = listed
        or rows_of({
          keys = keys,
          entries = entries,
          follow = follow,
          view = view,
          after_operator = after_operator,
          everything = top == 0,
        })
      view.sticky, view.everything = ports.sticky[table.concat(keys)], top == 0
      local cancel = offer(mode, keys, rows, names[#keys], view)
      local key = ports.read_key()
      if cancel then
        cancel()
      end
      local defined = top == 0 and key == "<C-]>" and view.chosen
      defined = defined and (defined.mapping or (entries_of.find(entries, defined.key) or {}).mapping)
      if defined then
        ports.hide()
        return ports.jump(defined)
      end
      local chosen = key == "<CR>" and view.chosen
      if chosen and chosen.folded and chosen.mapping then
        keys = { unpack(chosen.folded, 1, #chosen.folded - 1) }
        return ending.mapping(at(), chosen.mapping, chosen.folded[#chosen.folded])
      end
      key, view.filter = chosen and chosen.key or key, not chosen and view.filter or nil
      local entry = entries_of.find(entries, key)
      if view.press(key, #keys > 0 and entry or nil) then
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
      elseif choices_after(key) then
        keys, view = with(keys, key), menu_view.new()
      elseif not entry then
        return ending.unknown(at(), key)
      elseif entry.mapping and not entry.longer then
        return ending.mapping(at(), entry.mapping, key)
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
