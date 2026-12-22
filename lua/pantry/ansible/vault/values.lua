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
    local plain, source = deps.lock.open(deps.root(buf), value.label, text.join(value.vault, true))
    if not plain then
      deps.notify(words.not_opened(value.key, source))
    end
    return plain, source
  end

  local put_back = function(buf, value, source, plain)
    local sealed, problem = deps.lock.seal(deps.root(buf), value.label, source, plain)
    local now = sealed and inline.at(vim.api.nvim_buf_get_lines(buf, 0, -1, false), value.row)
    if not sealed then
      deps.notify(words.value_kept(value.key, problem))
    elseif not now or now.key ~= value.key then
      deps.notify(words.value_moved(value.key))
    else
      vim.api.nvim_buf_set_lines(
        buf,
        now.row - 1,
        now.last,
        false,
        inline.block(now.prefix, now.key, text.split(sealed), now.indent)
      )
      return true
    end
    return false
  end

  values.show = function(buf)
    local value = under_cursor(buf)
    if not value then
      return false
    end
    if not deps.approved(deps.root(buf)) then
      deps.notify(words.untrusted_key("K"))
      return true
    end
    local plain = reveal(buf, value)
    if plain then
      deps.float.show(vim.split(plain, "\n", { plain = true }), deps.group(), value.key)
    end
    return true
  end

  values.edit = function(buf)
    local value = under_cursor(buf)
    if not value then
      deps.notify(words.no_value())
      return
    end
    local plain, source = reveal(buf, value)
    if plain then
      deps.float.edit(value.key, vim.split(plain, "\n", { plain = true }), function(lines)
        return put_back(buf, value, source, table.concat(lines, "\n"))
      end, deps.group())
    end
  end

  values.encrypt = function(buf)
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local found = inline.plain(vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1])
    if not found then
      deps.notify(words.no_plain())
      return
    end
    local root = deps.root(buf)
    local label, unknown = deps.secrets.pick_label(root)
    if not label then
      if unknown then
        deps.notify(unknown)
      end
      return
    end
    local source, missing = deps.secrets.source(root, label, true)
    local sealed, problem = nil, missing
    if source then
      sealed, problem = deps.lock.seal(root, label, source, found.value)
    end
    if not sealed then
      deps.notify(words.value_kept(found.key, problem))
      return
    end
    local indent = found.prefix:gsub("%S", " ") .. "  "
    -- Undo would bring the plain value back, and 'undofile' would write it to disk.
    local levels = vim.bo[buf].undolevels
    vim.bo[buf].undolevels = -1
    local block = inline.block(found.prefix, found.key, text.split(sealed), indent)
    vim.api.nvim_buf_set_lines(buf, row - 1, row, false, block)
    -- U keeps the last line changed alone, here the plain one, until another line is changed alone.
    vim.api.nvim_buf_set_lines(buf, row, row + 1, false, { block[2] })
    vim.bo[buf].undolevels = levels
    deps.forget_undo(vim.api.nvim_buf_get_name(buf))
  end

  return values
end

return M
