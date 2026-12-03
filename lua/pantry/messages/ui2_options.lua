local is_target = function(value)
  return value == "cmd" or value == "msg" or value == "pager"
end

local is_height = function(value)
  return type(value) == "number" and value > 0 and (value < 1 or value % 1 == 0)
end

local is_timeout = function(value)
  return type(value) == "number" and value >= 0 and value % 1 == 0
end

local target_hint = '"cmd", "msg", or "pager"'

return function(opts)
  local path = "pantry.messages.ui2"
  vim.validate(path, opts, { "boolean", "table" }, true)
  if type(opts) ~= "table" then
    return
  end
  vim.validate(path .. ".enable", opts.enable, "boolean", true)
  vim.validate(path .. ".pager_char", opts.pager_char, "string", true)
  local msg = opts.msg
  path = path .. ".msg"
  vim.validate(path, msg, "table", true)
  if not msg then
    return
  end
  vim.validate(path .. ".target", msg.target, is_target, true, target_hint)
  if type(msg.targets) == "table" then
    for kind, target in pairs(msg.targets) do
      local target_path = ("%s.targets[%s]"):format(path, tostring(kind))
      vim.validate(target_path, kind, "string")
      vim.validate(target_path, target, is_target, target_hint)
    end
  else
    vim.validate(path .. ".targets", msg.targets, is_target, true, target_hint .. " or a table of targets")
  end
  for _, name in ipairs({ "cmd", "dialog", "msg", "pager" }) do
    local window_path = path .. "." .. name
    local window = msg[name]
    vim.validate(window_path, window, "table", true)
    if window then
      vim.validate(window_path .. ".height", window.height, is_height, true, "positive fraction or whole lines")
    end
  end
  if msg.msg then
    vim.validate(path .. ".msg.timeout", msg.msg.timeout, is_timeout, true, "nonnegative whole milliseconds")
  end
end
