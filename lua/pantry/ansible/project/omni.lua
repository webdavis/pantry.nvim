local M = {}

local OURS = "v:lua.require'pantry.ansible'.omnifunc"

local call = function(name, findstart, base)
  if type(name) == "function" then
    return name(findstart, base)
  elseif vim.startswith(name, "v:lua.") then
    return load("return " .. name:sub(7))()(findstart, base)
  end
  return vim.fn.call(name, { findstart, base })
end

M.new = function()
  local omni = {}
  local previous = {}
  local shown

  omni.attach = function(buf)
    previous[buf] = vim.bo[buf].omnifunc
    vim.bo[buf].omnifunc = OURS
  end

  omni.detach = function(buf)
    if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].omnifunc == OURS then
      vim.bo[buf].omnifunc = previous[buf] or ""
    end
    previous[buf] = nil
  end

  omni.complete = function(findstart, base, offer)
    local buf = vim.api.nvim_get_current_buf()
    local other = previous[buf] ~= "" and previous[buf] or nil
    if not other and #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/completion" }) > 0 then
      other = "v:lua.vim.lsp.omnifunc"
    end
    if findstart == 1 then
      shown = offer(buf)
      return shown and shown.col or (other and call(other, 1, base)) or -3
    elseif shown then
      return vim.tbl_filter(function(item)
        return vim.startswith(item.word, base)
      end, shown.items)
    end
    return other and call(other, 0, base) or {}
  end

  return omni
end

return M
