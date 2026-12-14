local M = {}

M.decide = function(moment)
  if not moment.asks or moment.shown == "this" then
    return nil
  elseif not moment.shown and moment.before_play and moment.quiet then
    return "open"
  end
  return "notify"
end

return M
