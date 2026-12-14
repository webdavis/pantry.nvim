local History = require("pantry.messages.core.history")

local M = {}

M.new = function(deps)
  local entries, earlier = {}, {}
  local wrapper, original

  local read_messages = function()
    return History.from_messages(deps.read_messages())
  end

  local add = function(kind, content, history)
    if not history then
      return
    end
    local text = {}
    local highlighted
    for _, chunk in ipairs(content) do
      text[#text + 1] = chunk[2]
      local name = not highlighted and deps.highlight(chunk[3])
      highlighted = History.first_highlight_level(highlighted, name)
    end
    entries[#entries + 1] = History.record(kind, text, highlighted, deps.now())
  end

  return {
    record = function()
      local messages = deps.ui2_messages()
      if not messages or type(messages.msg_show) ~= "function" or messages.msg_show == wrapper then
        return
      end
      local msg_show = messages.msg_show
      local current
      current = function(kind, content, replace_last, history, ...)
        if wrapper == current then
          pcall(add, kind, content, history)
        end
        return msg_show(kind, content, replace_last, history, ...)
      end
      wrapper, original = current, msg_show
      messages.msg_show = wrapper
      earlier = read_messages()
    end,
    stop = function()
      local messages = deps.ui2_messages()
      if messages and wrapper and messages.msg_show == wrapper then
        messages.msg_show = original
      end
      wrapper, original, entries, earlier = nil, nil, {}, {}
    end,
    newest_first = function()
      return History.newest_first(#entries > 0 and earlier or read_messages(), entries)
    end,
  }
end

return M
