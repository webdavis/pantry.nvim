local names = require("pantry.ansible.vault.core.names")
local text = require("pantry.ansible.vault.core.text")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local variables = {}

  local under_cursor = function(buf)
    local cursor = vim.api.nvim_win_get_cursor(0)
    return names.variable(vim.api.nvim_buf_get_lines(buf, cursor[1] - 1, cursor[1], false)[1], cursor[2])
  end

  local lines_of = function(root, path)
    local lines = deps.decrypted_lines(path)
    if lines then
      return lines
    end
    local cipher = deps.read(path)
    local plain, problem = deps.lock.open(root, text.label(cipher[1] or "") or "default", text.join(cipher, true))
    if not plain then
      deps.notify(words.not_opened(vim.fs.basename(path), problem))
      return nil
    end
    return (text.split(plain))
  end

  local locate = function(buf, name)
    local root = deps.root(buf)
    local folder = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
    for _, path in ipairs(names.order(deps.vault_files(root), folder)) do
      local lines = lines_of(root, path)
      if not lines then
        return nil
      end
      local row = names.defines(lines, name)
      if row then
        return path, row, root
      end
    end
    deps.notify(words.no_definition(not vim.b[buf].pantry_ansible_vault and name or nil))
  end

  variables.go = function(buf)
    local name = under_cursor(buf)
    if not name then
      return false
    end
    if not deps.approved(deps.root(buf)) then
      deps.notify(words.untrusted_key("gf"))
      return true
    end
    local path, row = locate(buf, name)
    if path then
      vim.cmd.edit(vim.fn.fnameescape(path))
      pcall(vim.api.nvim_win_set_cursor, 0, { row, 0 })
    end
    return true
  end

  variables.show = function(buf)
    local name = under_cursor(buf)
    if not name then
      return false
    end
    if not deps.approved(deps.root(buf)) then
      deps.notify(words.untrusted_key("K"))
      return true
    end
    local path, row, root = locate(buf, name)
    if path then
      deps.float.show({ words.defined_in(name, vim.fs.relpath(root, path) or path, row) }, deps.group(), name)
    end
    return true
  end

  return variables
end

return M
