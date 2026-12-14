local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local convert = {}

  local name_of = function(buf)
    return vim.fs.basename(vim.api.nvim_buf_get_name(buf))
  end

  local seal_into = function(buf, root, label, source, plain, failed)
    local cipher, problem = deps.lock.seal(root, label, source, plain)
    local saved = cipher ~= nil
    if saved then
      saved, problem = deps.replace(vim.api.nvim_buf_get_name(buf), cipher)
      problem = problem and { reason = problem }
    end
    if not saved then
      deps.notify(failed(name_of(buf), problem))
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
    local label, unknown = deps.secrets.pick_label(root)
    if not label then
      if unknown then
        deps.notify(unknown)
      end
      return
    end
    local source, missing = deps.secrets.source(root, label, true)
    if not source then
      deps.notify(words.not_saved(name_of(buf), missing))
      return
    end
    local plain = deps.files.whole_text(buf)
    if seal_into(buf, root, label, source, plain, words.not_saved) then
      deps.forget_undo(path)
      deps.files.adopt(buf, { root = root, label = label, source = source }, plain)
      vim.bo[buf].modified = false
      deps.checked(buf)
      deps.notify(words.encrypted(name_of(buf), label), vim.log.levels.INFO)
    end
  end

  convert.rekey = function(buf)
    local vault = deps.files.vault(buf)
    if not vault then
      deps.notify(words.no_vault_here())
      return
    end
    if deps.files.changed(buf) then
      deps.notify(words.changed_on_disk(name_of(buf)))
      return
    end
    local path = vim.api.nvim_buf_get_name(buf)
    local plain, problem = deps.lock.open(vault.root, vault.label, deps.read_text(path))
    local password
    if plain then
      password, problem = deps.secrets.new_password(vault.label)
    end
    if not password then
      deps.notify(words.not_rekeyed(name_of(buf), problem))
      return
    end
    local source = { password = password }
    if seal_into(buf, vault.root, vault.label, source, plain, words.not_rekeyed) then
      local from_source = vault.source.password == nil
      deps.secrets.remember(vault.root, vault.label, password)
      deps.files.adopt(buf, { root = vault.root, label = vault.label, source = source }, plain)
      deps.notify(words.rekeyed(name_of(buf), from_source), vim.log.levels.INFO)
    end
  end

  convert.decrypt = function(buf)
    if not deps.files.vault(buf) then
      deps.notify(words.no_vault_here())
      return
    end
    if deps.files.changed(buf) then
      deps.notify(words.changed_on_disk(name_of(buf)))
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
