local gradient = require("pantry.sticky-context.present.gradient")

local M = {}

local KEPT_SATURATION = 0.15
local DARK_LIGHTNESS = 0.55
local LIGHT_DARKENING = 0.04
local BAND_STEP = 0.05

local channels = function(rgb)
  return math.floor(rgb / 0x10000) % 0x100 / 255, math.floor(rgb / 0x100) % 0x100 / 255, rgb % 0x100 / 255
end

local to_hsl = function(rgb)
  local r, g, b = channels(rgb)
  local high, low = math.max(r, g, b), math.min(r, g, b)
  local lightness = (high + low) / 2
  if high == low then
    return 0, 0, lightness
  end
  local spread = high - low
  local saturation = lightness > 0.5 and spread / (2 - high - low) or spread / (high + low)
  local hue
  if high == r then
    hue = (g - b) / spread + (g < b and 6 or 0)
  elseif high == g then
    hue = (b - r) / spread + 2
  else
    hue = (r - g) / spread + 4
  end
  return hue / 6, saturation, lightness
end

local channel = function(p, q, t)
  t = t % 1
  if t < 1 / 6 then
    return p + (q - p) * 6 * t
  elseif t < 1 / 2 then
    return q
  elseif t < 2 / 3 then
    return p + (q - p) * (2 / 3 - t) * 6
  end
  return p
end

local from_hsl = function(hue, saturation, lightness)
  lightness = math.min(math.max(lightness, 0), 1)
  local q = lightness < 0.5 and lightness * (1 + saturation) or lightness + saturation - lightness * saturation
  local p = 2 * lightness - q
  local rgb = 0
  for index, offset in ipairs({ 1 / 3, 0, -1 / 3 }) do
    local value = saturation == 0 and lightness or channel(p, q, hue + offset)
    rgb = rgb + math.floor(value * 255 + 0.5) * 0x100 ^ (3 - index)
  end
  return rgb
end

-- Takes most of the colour out of the background and darkens it, a little on a light scheme.
M.header = function(background, light)
  local hue, saturation, lightness = to_hsl(background)
  lightness = light and lightness - LIGHT_DARKENING or lightness * DARK_LIGHTNESS
  return from_hsl(hue, saturation * KEPT_SATURATION, lightness)
end

-- Moves the header background one step toward the text: lighter on a dark scheme, darker on a light one.
M.band = function(header, light)
  local hue, saturation, lightness = to_hsl(header)
  return from_hsl(hue, saturation, lightness + (light and -BAND_STEP or BAND_STEP))
end

local CUBE = { 0, 95, 135, 175, 215, 255 }

local distance = function(r, g, b, to_r, to_g, to_b)
  return (r - to_r) ^ 2 + (g - to_g) ^ 2 + (b - to_b) ^ 2
end

-- Finds the colour of the 256-colour terminal palette nearest to rgb, leaving out the 16 the user sets.
M.terminal = function(rgb)
  local r, g, b = channels(rgb)
  r, g, b = r * 255, g * 255, b * 255
  local best, nearest = math.huge, nil
  for index = 0, 215 do
    local cube_r, cube_g, cube_b =
      CUBE[math.floor(index / 36) + 1], CUBE[math.floor(index / 6) % 6 + 1], CUBE[index % 6 + 1]
    local far = distance(r, g, b, cube_r, cube_g, cube_b)
    if far < best then
      best, nearest = far, 16 + index
    end
  end
  for index = 0, 23 do
    local grey = 8 + 10 * index
    local far = distance(r, g, b, grey, grey, grey)
    if far < best then
      best, nearest = far, 232 + index
    end
  end
  return nearest
end

-- Gives the terminal colours of the header and the band, each kept off the text's and the other's.
M.terminal_layers = function(text, header, band, light)
  local step = light and -1 or 1
  local header_index = M.terminal(header)
  if header_index == text then
    header_index = header_index - 1
  end
  local band_index = M.terminal(band)
  while band_index == text or band_index == header_index do
    band_index = band_index + step
  end
  return header_index, band_index
end

local linear = function(value)
  return value <= 0.03928 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
end

local luminance = function(rgb)
  local r, g, b = channels(rgb)
  return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
end

M.contrast = function(a, b)
  local high, low = math.max(luminance(a), luminance(b)), math.min(luminance(a), luminance(b))
  return (high + 0.05) / (low + 0.05)
end

local FLOOR = 3
local STEPS = 20

-- Moves fg toward the text colour in small steps until it reads at 3 to 1 on bg.
M.legible = function(fg, bg, text)
  for step = 0, STEPS do
    local moved = gradient.blend(fg, text, step / STEPS)
    if M.contrast(moved, bg) >= FLOOR then
      return moved
    end
  end
  return text
end

return M
