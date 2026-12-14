local warnings = require("pantry.ansible.project.present.warnings")

local M = {}

local DELAY = 300

M.new = function(deps)
  local diagnostics = {}
  local namespace = vim.api.nvim_create_namespace("pantry.ansible.warnings")
  local pending = {}

  local cancel = function(buf)
    if pending[buf] then
      pending[buf]()
      pending[buf] = nil
    end
  end

  diagnostics.show = function(buf, found)
    vim.diagnostic.set(
      namespace,
      buf,
      vim.tbl_map(function(warning)
        return {
          lnum = warning.row,
          col = warning.col,
          end_col = warning.end_col,
          severity = vim.diagnostic.severity.WARN,
          source = "ansible",
          message = warnings.message(warning),
        }
      end, found)
    )
  end

  diagnostics.later = function(buf, run)
    cancel(buf)
    pending[buf] = deps.defer(function()
      pending[buf] = nil
      if vim.api.nvim_buf_is_valid(buf) then
        run(buf)
      end
    end, DELAY)
  end

  diagnostics.clear = function(buf)
    cancel(buf)
    if vim.api.nvim_buf_is_valid(buf) then
      vim.diagnostic.reset(namespace, buf)
    end
  end

  return diagnostics
end

return M
