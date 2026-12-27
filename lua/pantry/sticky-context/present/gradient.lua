local M = {}

local CHANNELS = { 0x10000, 0x100, 0x1 }

local blend = function(from, to, share)
  local colour = 0
  for _, unit in ipairs(CHANNELS) do
    local low = math.floor(from / unit) % 0x100
    local high = math.floor(to / unit) % 0x100
    colour = colour + math.floor(low + (high - low) * share + 0.5) * unit
  end
  return colour
end

M.blend = blend

M.across = function(stops, count)
  local colours = {}
  for index = 1, count do
    local place = (index - 1) / math.max(count - 1, 1) * (#stops - 1)
    local stop = math.min(math.floor(place) + 1, #stops - 1)
    colours[index] = blend(stops[stop], stops[stop + 1], place - (stop - 1))
  end
  return colours
end

return M
