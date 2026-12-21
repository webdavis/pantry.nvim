local health_lines = require("pantry.ansible.vault.present.health")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {} }
  local group

  local notify = deps.notify
  local secrets, files, float, warning = deps.secrets, deps.files, deps.float, deps.warning
  local values, variables, diff, convert = deps.values, deps.variables, deps.diff, deps.convert

  local only_vault_answers = function(buf, key)
    if not vim.b[buf].pantry_ansible_vault then
      return false
    end
    notify(words.vault_only(key))
    return true
  end

  part.lookups = {
    K = function(buf)
      return values.show(buf) or variables.show(buf) or only_vault_answers(buf, "K")
    end,
    gf = function(buf)
      return variables.go(buf) or only_vault_answers(buf, "gf")
    end,
  }

  part.actions["vault edit"] = {
    desc = "Edit the inline !vault value under the cursor",
    run = values.edit,
  }

  part.actions["vault encrypt-value"] = {
    desc = "Encrypt the plain value under the cursor as an inline !vault value",
    run = values.encrypt,
  }

  part.actions["vault diff"] = {
    desc = "Show what changed in this vault since the last commit, decrypted",
    run = diff.show,
  }

  part.actions["vault encrypt"] = {
    desc = "Encrypt this plain file as a vault",
    run = convert.encrypt,
  }

  part.actions["vault decrypt"] = {
    desc = "Write this vault as plain text, after a question",
    run = convert.decrypt,
  }

  part.actions["vault rekey"] = {
    desc = "Encrypt this vault with a new password",
    run = convert.rekey,
  }

  part.validate = function() end

  part.setup = function()
    group = vim.api.nvim_create_augroup("pantry.ansible.vault", {})
    deps.use_group(group)
    files.start(group)
    warning.start(group)
  end

  part.disable = function(carry)
    if group then
      vim.api.nvim_del_augroup_by_id(group)
      group = nil
      deps.use_group(nil)
    end
    float.close_all()
    diff.close_all()
    warning.stop()
    local dropped = files.stop(carry)
    if not carry then
      secrets.clear()
    end
    if #dropped > 0 then
      notify(words.dropped(dropped))
    end
  end

  part.health = function(report)
    local root = deps.project(vim.fs.joinpath(vim.fn.getcwd(), "ansible.cfg"))
    local argv = root and deps.program(root)
    local lines = health_lines.lines({
      root = root,
      argv = argv,
      found = argv and vim.fn.executable(argv[1]) == 1,
      password = root and deps.has_password_source(root),
    })
    for _, line in ipairs(lines) do
      report[line[1]](line[2])
    end
  end

  return part
end

return M
