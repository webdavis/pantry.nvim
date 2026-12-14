local health_lines = require("pantry.ansible.vault.present.health")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {} }
  local group

  local notify = function(message, level)
    deps.notify(message, level or vim.log.levels.WARN)
  end

  local secrets = require("pantry.ansible.vault.secrets").new({
    has_password_source = deps.has_password_source,
    ask = deps.ask,
    identities = deps.identities,
    input = deps.input,
  })
  local lock = require("pantry.ansible.vault.lock").new({
    secrets = secrets,
    system = deps.system,
    program = deps.program,
    script = deps.script,
    identities = deps.identities,
    password_file = deps.password_file,
  })
  local files = require("pantry.ansible.vault.files").new({
    lock = lock,
    notify = notify,
    project = deps.project,
    encrypted = deps.encrypted,
    replace = deps.replace,
    hash = deps.hash,
  })
  local float = require("pantry.ansible.vault.float").new({ notify = notify })
  local root = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    return deps.project(path) or vim.fs.dirname(path)
  end
  local current_group = function()
    return group
  end
  local values = require("pantry.ansible.vault.values").new({
    lock = lock,
    secrets = secrets,
    notify = notify,
    float = float,
    root = root,
    group = current_group,
    forget_undo = deps.forget_undo,
  })
  local variables = require("pantry.ansible.vault.variables").new({
    lock = lock,
    notify = notify,
    float = float,
    root = root,
    group = current_group,
    decrypted_lines = files.lines,
    vault_files = deps.vault_files,
    read = deps.read,
  })
  local diff = require("pantry.ansible.vault.diff").new({
    lock = lock,
    notify = notify,
    root = root,
    vault = files.vault,
    system = deps.system,
  })
  local warning = require("pantry.ansible.vault.exposed").new({ project = deps.project })
  local convert = require("pantry.ansible.vault.convert").new({
    lock = lock,
    secrets = secrets,
    files = files,
    notify = notify,
    project = deps.project,
    confirm = deps.confirm,
    read_text = deps.read_text,
    replace = deps.replace,
    forget_undo = deps.forget_undo,
    checked = warning.check,
  })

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
    files.start(group)
    warning.start(group)
  end

  part.disable = function(carry)
    if group then
      vim.api.nvim_del_augroup_by_id(group)
      group = nil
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
