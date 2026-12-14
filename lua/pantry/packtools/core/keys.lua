local validate = require("pantry.validate")

local M = {}

local flags = { silent = true, nowait = true, expr = true }

local known = { [1] = true, [2] = true, desc = true, mode = true, silent = true, nowait = true, expr = true }

local wrong_in = function(written)
  if type(written) ~= "table" then
    return "must be a table"
  end
  for field in pairs(written) do
    if not known[field] then
      return "has an unknown field " .. tostring(field)
    end
  end
  if type(written[1]) ~= "string" or written[1] == "" then
    return "needs keys as its first item"
  end
  if type(written[2]) ~= "string" and type(written[2]) ~= "function" then
    return "needs a function or text as its second item"
  end
  local mode = written.mode
  if mode ~= nil and type(mode) ~= "string" and not validate.argv(mode) then
    return "has a mode that is not text or a list of text"
  end
  if written.desc ~= nil and type(written.desc) ~= "string" then
    return "has a desc that is not text"
  end
  for flag in vim.spairs(flags) do
    if written[flag] ~= nil and type(written[flag]) ~= "boolean" then
      return ("has a %s that is not true or false"):format(flag)
    end
  end
  if written.expr and type(written[2]) == "string" then
    return "has expr, which needs a function"
  end
end

local key_of = function(written)
  local mode = written.mode or "n"
  return {
    lhs = written[1],
    rhs = written[2],
    mode = type(mode) == "string" and { mode } or mode,
    desc = written.desc,
    silent = written.silent,
    nowait = written.nowait,
    expr = written.expr,
  }
end

M.read = function(value)
  if value == nil then
    return nil, {}
  end
  if not vim.islist(value) then
    return nil, { "must be a list of keys" }
  end
  local keys, problems = {}, {}
  for at, written in ipairs(value) do
    local wrong = wrong_in(written)
    if wrong then
      problems[#problems + 1] = ("key %d %s"):format(at, wrong)
    else
      keys[#keys + 1] = key_of(written)
    end
  end
  return keys, problems
end

-- A <Cmd> ends the pending command and a plugin's setup may move to another window, so the operator,
-- the visual selection, the register and the count are given again after the load.
M.prefix = function(mode, count, register, operator)
  local counted = count > 0 and tostring(count) or ""
  local named = '"' .. register
  if mode:sub(1, 2) == "no" then
    return "<Esc>", named .. counted .. operator .. mode:sub(3)
  end
  if mode:match("^[vV\22]") then
    return "<Esc>", "gv" .. named .. counted
  end
  if mode:sub(1, 1) == "n" then
    return "", named .. counted
  end
  return "", ""
end

M.mapping = function(key, ports)
  local text = type(key.rhs) == "string"
  return {
    mode = key.mode,
    lhs = key.lhs,
    opts = {
      desc = key.desc,
      silent = key.silent,
      nowait = key.nowait,
      expr = text or key.expr,
      remap = text or nil,
    },
    callback = function()
      if text and ports.loaded() then
        return key.rhs
      end
      if text then
        local leave, prefix = M.prefix(ports.pending())
        return leave .. ports.deferred(ports.load) .. prefix .. key.rhs
      end
      ports.load()
      return key.rhs()
    end,
  }
end

return M
