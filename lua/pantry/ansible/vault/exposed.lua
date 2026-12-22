local exposed = require("pantry.ansible.vault.core.exposed")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local warning = {}
  local namespace = vim.api.nvim_create_namespace("pantry.ansible.vault.exposed")

  local check = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    local name = vim.fs.basename(path)
    local warns = exposed.named_like_vault(name)
      and vim.bo[buf].buftype == ""
      and not vim.b[buf].pantry_ansible_vault
      and deps.project(path) ~= nil
      and exposed.warns(name, vim.api.nvim_buf_get_lines(buf, 0, -1, false))
    if warns then
      vim.diagnostic.set(namespace, buf, {
        { lnum = 0, col = 0, severity = vim.diagnostic.severity.WARN, message = words.not_encrypted(name) },
      })
    elseif #vim.diagnostic.get(buf, { namespace = namespace }) > 0 then
      vim.diagnostic.reset(namespace, buf)
    end
  end

  warning.check = check

  warning.start = function(group)
    vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
      group = group,
      callback = function(event)
        check(event.buf)
      end,
    })
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buf) then
        check(buf)
      end
    end
  end

  warning.stop = function()
    vim.diagnostic.reset(namespace)
  end

  return warning
end

return M
