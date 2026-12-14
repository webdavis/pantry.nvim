local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local convert = {}

  local name_of = function(buf)
    return vim.fs.basename(vim.api.nvim_buf_get_name(buf))
  end

  local pick_label = function(root)
    local labels = deps.identities(root)
    if #labels == 1 then
      return labels[1]
    end
    local picked = vim.trim(deps.input(words.ask_id(labels), labels[1]))
    return vim.tbl_contains(labels, picked) and picked or nil
  end

  local seal_into = function(buf, root, label, source, plain)
    local cipher, problem = deps.lock.seal(root, label, source, plain)
    local saved = cipher ~= nil
    if saved then
      saved, problem = deps.replace(vim.api.nvim_buf_get_name(buf), cipher)
      problem = problem and { reason = problem }
    end
    if not saved then
      deps.notify(words.not_saved(name_of(buf), problem))
    end
    return saved
  end

  convert.encrypt = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    local root = path ~= "" and deps.project(path)
    if not root or vim.bo[buf].buftype ~= "" or deps.files.vault(buf) then
      deps.notify(words.not_plain_file())
      return
    end
    local label = pick_label(root)
    if not label then
      return
    end
    local source, missing = deps.secrets.source(root, label, true)
    if not source then
      deps.notify(words.not_saved(name_of(buf), missing))
      return
    end
    local plain = deps.files.whole_text(buf)
    if seal_into(buf, root, label, source, plain) then
      deps.forget_undo(path)
      deps.files.adopt(buf, { root = root, label = label, source = source }, plain)
      vim.bo[buf].modified = false
      deps.checked(buf)
      deps.notify(words.encrypted(name_of(buf), label), vim.log.levels.INFO)
    end
  end

  convert.decrypt = function(buf)
    if not deps.files.vault(buf) then
      deps.notify(words.no_vault_here())
      return
    end
    if not deps.confirm(words.decrypt_question(name_of(buf))) then
      return
    end
    local saved, problem = deps.replace(vim.api.nvim_buf_get_name(buf), deps.files.whole_text(buf))
    if not saved then
      deps.notify(words.not_saved(name_of(buf), { reason = problem }))
      return
    end
    deps.files.release(buf)
    vim.bo[buf].modified = false
    deps.checked(buf)
  end

  return convert
end

return M
