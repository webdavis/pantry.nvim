local M = {}

M.mix = function(colour, background, strength)
  local mixed = 0
  for _, shift in ipairs({ 65536, 256, 1 }) do
    local a, b = math.floor(colour / shift) % 256, math.floor(background / shift) % 256
    mixed = mixed + math.floor((a * strength + b * (100 - strength)) / 100 + 0.5) * shift
  end
  return mixed
end

return M
