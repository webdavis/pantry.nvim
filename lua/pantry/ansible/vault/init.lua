local config = require("pantry.ansible.vault.core.config")
local project = require("pantry.ansible.core.project")
local trust = require("pantry.ansible.trust")

local here = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))

local read = function(path)
  return vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
end

local environment = function()
  return {
    ANSIBLE_VAULT_PASSWORD_FILE = vim.env.ANSIBLE_VAULT_PASSWORD_FILE,
    ANSIBLE_VAULT_IDENTITY_LIST = vim.env.ANSIBLE_VAULT_IDENTITY_LIST,
  }
end

local settings_file = function(root)
  return vim.env.ANSIBLE_CONFIG or vim.fs.joinpath(root, "ansible.cfg")
end

local settings = function(root)
  return read(settings_file(root))
end

local starts_as_vault = function(path)
  local file = io.open(path, "rb")
  local head = file and file:read(15)
  if file then
    file:close()
  end
  return head == "$ANSIBLE_VAULT;"
end

local editor = {
  script = vim.fs.joinpath(here, "password"),
  read = read,
  encrypted = starts_as_vault,
  vault_files = function(root)
    local found = {}
    local visible = function(dir)
      return not vim.fs.basename(dir):match("^%.")
    end
    for name, kind in vim.fs.dir(root, { depth = 10, skip = visible }) do
      local path = vim.fs.joinpath(root, name)
      if kind == "file" and starts_as_vault(path) then
        found[#found + 1] = path
      end
    end
    return found
  end,
  project = function(path)
    return path ~= "" and vim.fs.root(path, "ansible.cfg") or nil
  end,
  program = function(root)
    return project.program("ansible-vault", {
      root = root,
      uv_lock = vim.uv.fs_stat(vim.fs.joinpath(root, "uv.lock")) ~= nil,
      venv = vim.fn.isdirectory(vim.fs.joinpath(root, ".venv", "bin")) == 1,
    })
  end,
  has_password_source = function(root)
    return config.has_password_source(environment(), settings(root))
  end,
  identities = function(root)
    return config.identities(environment(), settings(root))
  end,
  password_file = function(root)
    local file = config.password_file(environment(), settings(root))
    if not file then
      return nil
    end
    file = vim.fs.normalize(file)
    return vim.fn.isabsolutepath(file) == 1 and file
      or vim.fs.joinpath(vim.fs.dirname(vim.fn.fnamemodify(settings_file(root), ":p")), file)
  end,
  input = function(prompt, default)
    local asked, answer = pcall(vim.fn.input, prompt, default)
    vim.cmd.redraw()
    return asked and answer or ""
  end,
  confirm = function(question)
    local asked, choice = pcall(vim.fn.confirm, question, "&Decrypt\n&Cancel", 2)
    return asked and choice == 1
  end,
  read_text = function(path)
    local file = io.open(path, "rb")
    local data = file and file:read("*a") or ""
    if file then
      file:close()
    end
    return data
  end,
  forget_undo = function(path)
    vim.uv.fs_unlink(vim.fn.undofile(path))
  end,
  ask = function(prompt)
    local asked, answer = pcall(vim.fn.inputsecret, prompt)
    vim.cmd.redraw()
    vim.api.nvim_echo({ { "" } }, false, {})
    return asked and answer or ""
  end,
  system = function(argv, opts)
    local started, process = pcall(vim.system, argv, vim.tbl_extend("force", opts, { detach = true }))
    if not started then
      return { problem = { reason = argv[1] .. " does not run" } }
    end
    local waited, result = pcall(process.wait, process)
    if not waited then
      return { problem = { reason = "it was interrupted" } }
    end
    return result
  end,
  replace = require("pantry.ansible.vault.disk").replace,
  hash = function(text)
    return vim.fn.sha256(text)
  end,
  notify = function(message, level)
    local source = debug.getinfo(vim.notify, "S").source
    if not (source:match("vim/_editor%.lua$") or source:match("vim/_core/editor")) then
      vim.notify(message, level)
      return
    end
    -- A notice longer than the command line stops Neovim at a Press ENTER prompt. With 'shortmess' T, :echomsg
    -- shortens only what is shown, and :messages keeps the whole notice. It shortens nothing while a typed command
    -- runs, so the notice waits until the command is done.
    local highlight = level == vim.log.levels.ERROR and "ErrorMsg" or level == vim.log.levels.WARN and "WarningMsg"
    vim.schedule(function()
      local before = vim.o.shortmess
      vim.opt.shortmess:append("T")
      vim.cmd.echohl(highlight or "None")
      vim.cmd.echomsg(vim.fn.string(message))
      vim.cmd.echohl("None")
      vim.o.shortmess = before
    end)
  end,
}

local group
local notify = function(message, level)
  editor.notify(message, level or vim.log.levels.WARN)
end
local root = function(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  return editor.project(path) or vim.fs.dirname(path)
end
local current_group = function()
  return group
end

local secrets = require("pantry.ansible.vault.secrets").new({
  allow = trust.allow,
  has_password_source = editor.has_password_source,
  ask = editor.ask,
  identities = editor.identities,
  input = editor.input,
})
local lock = require("pantry.ansible.vault.lock").new({
  allow = trust.allow,
  secrets = secrets,
  system = editor.system,
  program = editor.program,
  script = editor.script,
  identities = editor.identities,
  password_file = editor.password_file,
})
local files = require("pantry.ansible.vault.files").new({
  lock = lock,
  notify = notify,
  project = editor.project,
  encrypted = editor.encrypted,
  replace = editor.replace,
  hash = editor.hash,
})
local float = require("pantry.ansible.vault.float").new({ notify = notify })
local warning = require("pantry.ansible.vault.exposed").new({ project = editor.project })

return require("pantry.ansible.vault.part").new({
  notify = notify,
  project = editor.project,
  program = editor.program,
  has_password_source = editor.has_password_source,
  use_group = function(id)
    group = id
  end,
  secrets = secrets,
  files = files,
  float = float,
  warning = warning,
  values = require("pantry.ansible.vault.values").new({
    lock = lock,
    secrets = secrets,
    notify = notify,
    approved = trust.approved,
    float = float,
    root = root,
    group = current_group,
    forget_undo = editor.forget_undo,
  }),
  variables = require("pantry.ansible.vault.variables").new({
    lock = lock,
    notify = notify,
    approved = trust.approved,
    float = float,
    root = root,
    group = current_group,
    decrypted_lines = files.lines,
    vault_files = editor.vault_files,
    read = editor.read,
  }),
  diff = require("pantry.ansible.vault.diff").new({
    lock = lock,
    allow = trust.allow,
    notify = notify,
    root = root,
    vault = files.vault,
    system = editor.system,
  }),
  convert = require("pantry.ansible.vault.convert").new({
    lock = lock,
    secrets = secrets,
    files = files,
    notify = notify,
    project = editor.project,
    confirm = editor.confirm,
    read_text = editor.read_text,
    replace = editor.replace,
    forget_undo = editor.forget_undo,
    checked = warning.check,
  }),
})
