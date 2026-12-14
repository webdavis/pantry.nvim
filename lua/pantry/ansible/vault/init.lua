local config = require("pantry.ansible.vault.core.config")
local project = require("pantry.ansible.core.project")

local here = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))

local read = function(path)
  return vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
end

return require("pantry.ansible.vault.part").new({
  script = vim.fs.joinpath(here, "password"),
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
    local env = {
      ANSIBLE_VAULT_PASSWORD_FILE = vim.env.ANSIBLE_VAULT_PASSWORD_FILE,
      ANSIBLE_VAULT_IDENTITY_LIST = vim.env.ANSIBLE_VAULT_IDENTITY_LIST,
    }
    return config.has_password_source(env, read(vim.env.ANSIBLE_CONFIG or vim.fs.joinpath(root, "ansible.cfg")))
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
})
