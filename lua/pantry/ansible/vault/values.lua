local inline = require("pantry.ansible.vault.core.inline")
local text = require("pantry.ansible.vault.core.text")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local values = {}

  local under_cursor = function(buf)
    local row = vim.api.nvim_win_get_cursor(0)[1]
    return inline.at(vim.api.nvim_buf_get_lines(buf, 0, -1, false), row)
  end

  local reveal = function(buf, value)
    local plain, problem = deps.lock.open(deps.root(buf), value.label, text.join(value.vault, true))
    if not plain then
      deps.notify(words.not_opened(value.key, problem))
    end
    return plain
  end

  values.show = function(buf)
    local value = under_cursor(buf)
    if not value then
      return false
    end
    local plain = reveal(buf, value)
    if plain then
      deps.float.show(vim.split(plain, "\n", { plain = true }), deps.group())
    end
    return true
  end

  return values
end

return M
