local entries_of = require("pantry.keytools.core.menu.entries")

local M = {}

local with = function(keys, key)
  local longer = { unpack(keys) }
  longer[#longer + 1] = key
  return longer
end

M.new = function(ports)
  local ending = {}

  local run = function(record, ...)
    ports.used(record)
    return ports.run(record, ...)
  end

  local typed_through = function(at, key)
    if not at.pending then
      return ports.pass(with(at.keys, key), at.count, at.register)
    end
    local typed_before = at.before(at.pending)
    local after = { unpack(at.keys, #(typed_before or {}) + #at.pending.keys + 1) }
    if key ~= "<CR>" or #after > 0 then
      after[#after + 1] = key
    end
    return run(at.pending, at.count, at.register, typed_before, #after > 0 and after or nil)
  end

  ending.unknown = function(at, key)
    ports.hide()
    return typed_through(at, key)
  end

  ending.mapping = function(at, mapping, key)
    ports.hide()
    if ports.sticky[table.concat(at.keys)] then
      ports.again(at.keys)
    end
    if mapping.label then
      return typed_through(at, key)
    end
    if entries_of.neovims_own(mapping) then
      return ports.pass(with(at.keys, key), at.count, at.register)
    end
    return run(mapping, at.count, at.register, at.before(mapping))
  end

  return ending
end

return M
